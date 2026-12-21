mod worker;

use serde::{Deserialize, Serialize};
use serde_json::{json, value::RawValue, Value};
use std::{
    collections::HashSet,
    env,
    io::{self, BufRead, Write},
    path::PathBuf,
};
use worker::Worker;

const TOOLS: &[u8] = include_bytes!("../../dist/native/tools.json");
const SERVER: &[u8] = include_bytes!("../../dist/native/server.json");
const MAX_FRAME: u64 = 10 * 1024 * 1024;

#[derive(Deserialize)]
struct Manifest {
    init: Value,
    versions: Vec<String>,
    names: HashSet<String>,
    worker: String,
}

#[derive(Debug, Deserialize, Serialize, PartialEq)]
#[serde(untagged)]
enum Id {
    Number(i64),
    Text(String),
}

#[derive(Deserialize)]
struct Request<'a> {
    jsonrpc: String,
    id: Option<Id>,
    method: String,
    #[serde(borrow)]
    params: Option<&'a RawValue>,
}

#[derive(Deserialize)]
#[serde(rename_all = "camelCase")]
struct Initialize {
    protocol_version: String,
    client_info: ClientInfo,
    capabilities: Value,
}

#[derive(Deserialize)]
struct ClientInfo {
    name: String,
    version: String,
}

#[derive(Deserialize)]
struct Call<'a> {
    name: String,
    #[serde(borrow, default = "no_args")]
    arguments: &'a RawValue,
}

fn no_args() -> &'static RawValue {
    serde_json::from_str("{}").unwrap()
}

#[derive(Deserialize)]
#[serde(rename_all = "camelCase")]
struct Cancel {
    request_id: Id,
}

fn reply(id: &Id, result: &[u8]) -> io::Result<()> {
    let mut out = io::stdout().lock();
    out.write_all(br#"{"jsonrpc":"2.0","id":"#)?;
    serde_json::to_writer(&mut out, id)?;
    out.write_all(br#","result":"#)?;
    out.write_all(result)?;
    out.write_all(b"}\n")?;
    out.flush()
}

fn error(id: Option<&Id>, code: i32, message: &str) -> io::Result<()> {
    let response = json!({"jsonrpc":"2.0","id":id,"error":{"code":code,"message":message}});
    let mut out = io::stdout().lock();
    writeln!(out, "{response}")?;
    out.flush()
}

fn frame(reader: &mut impl BufRead, buf: &mut Vec<u8>) -> io::Result<bool> {
    buf.clear();
    let n = io::Read::take(&mut *reader, MAX_FRAME + 1).read_until(b'\n', buf)?;
    if n as u64 > MAX_FRAME {
        if !buf.ends_with(b"\n") {
            reader.skip_until(b'\n')?;
        }
        return Err(io::Error::new(
            io::ErrorKind::InvalidData,
            "Frame too large",
        ));
    }
    Ok(n != 0)
}

struct Server {
    manifest: Manifest,
    initialized: bool,
    worker: Worker,
}

impl Server {
    fn dispatch(&mut self, frame: &[u8]) -> io::Result<()> {
        let request: Request = match serde_json::from_slice(frame) {
            Ok(request) => request,
            Err(e) if e.is_data() => return error(None, -32600, "Invalid request"),
            Err(_) => return error(None, -32700, "Parse error"),
        };
        if request.jsonrpc != "2.0" {
            return error(request.id.as_ref(), -32600, "Invalid request");
        }
        let params = request.params.map_or("{}", RawValue::get);
        let Some(id) = request.id else {
            if request.method == "notifications/cancelled" {
                if let Ok(cancel) = serde_json::from_str::<Cancel>(params) {
                    self.worker.cancel(&cancel.request_id)?;
                }
            }
            return Ok(());
        };
        let invalid = || error(Some(&id), -32602, "Invalid params");
        if !params.starts_with('{') {
            return invalid();
        }
        if self.worker.pending(&id) {
            return error(Some(&id), -32600, "Duplicate request ID");
        }
        match request.method.as_str() {
            "ping" => reply(&id, b"{}"),
            "initialize" => {
                if self.initialized {
                    return error(Some(&id), -32600, "Already initialized");
                }
                let Ok(init) = serde_json::from_str::<Initialize>(params) else {
                    return invalid();
                };
                if !init.capabilities.is_object()
                    || init.client_info.name.is_empty()
                    || init.client_info.version.is_empty()
                {
                    return invalid();
                }
                let versions = &self.manifest.versions;
                let version = if versions.contains(&init.protocol_version) {
                    &init.protocol_version
                } else {
                    &versions[0]
                };
                self.manifest.init["protocolVersion"] = json!(version);
                self.initialized = true;
                reply(&id, &serde_json::to_vec(&self.manifest.init)?)
            }
            _ if !self.initialized => error(Some(&id), -32002, "Server not initialized"),
            "tools/list" => reply(&id, TOOLS),
            "tools/call" => {
                let Ok(call) = serde_json::from_str::<Call>(params) else {
                    return invalid();
                };
                if !self.manifest.names.contains(&call.name) {
                    return error(Some(&id), -32602, "Tool not found");
                }
                let args = call.arguments.get();
                if !args.starts_with('{') || args.contains('\r') {
                    return invalid();
                }
                self.worker.call(id, &call.name, args)
            }
            _ => error(Some(&id), -32601, "Method not found"),
        }
    }
}

fn run() -> io::Result<()> {
    let mut args = env::args_os().skip(1);
    let node = match (args.next(), args.next(), args.next()) {
        (None, None, None) => PathBuf::from("node"),
        (Some(flag), Some(path), None) if flag == "--node" => PathBuf::from(path),
        _ => {
            return Err(io::Error::new(
                io::ErrorKind::InvalidInput,
                "Expected --node <path>",
            ))
        }
    };
    let manifest: Manifest = serde_json::from_slice(SERVER)?;
    let script = env::current_exe()?.with_file_name(&manifest.worker);
    let worker = Worker::start(&node, &script)?;
    let mut server = Server {
        manifest,
        worker,
        initialized: false,
    };
    eprintln!("[Dex MCP] Ready. Rust stdio server");
    let mut input = io::stdin().lock();
    let mut line = Vec::new();
    loop {
        match frame(&mut input, &mut line) {
            Ok(false) => return Ok(()),
            Ok(true) => server.dispatch(&line)?,
            Err(e) if e.kind() == io::ErrorKind::InvalidData => {
                error(None, -32600, "Frame too large")?
            }
            Err(e) => return Err(e),
        }
    }
}

fn main() {
    if let Err(e) = run() {
        if e.kind() != io::ErrorKind::BrokenPipe {
            eprintln!("[Dex MCP] {e}");
            std::process::exit(1);
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn manifest_and_catalog_agree() {
        let manifest: Manifest = serde_json::from_slice(SERVER).unwrap();
        let catalog: Value = serde_json::from_slice(TOOLS).unwrap();
        let tools = catalog["tools"].as_array().unwrap();
        assert_eq!(tools.len(), manifest.names.len());
        for tool in tools {
            assert!(manifest.names.contains(tool["name"].as_str().unwrap()));
        }
        assert_eq!(
            manifest.init["serverInfo"]["version"],
            env!("CARGO_PKG_VERSION")
        );
        assert!(!manifest.versions.is_empty());
        assert!(!TOOLS.contains(&b'\n'));
    }

    #[test]
    fn oversized_frame_does_not_consume_next_message() {
        let mut data = vec![b'x'; MAX_FRAME as usize + 20];
        data.extend_from_slice(b"\n{}\r\n");
        let mut input = data.as_slice();
        let mut buf = Vec::new();
        assert_eq!(
            frame(&mut input, &mut buf).unwrap_err().kind(),
            io::ErrorKind::InvalidData
        );
        assert!(frame(&mut input, &mut buf).unwrap());
        assert_eq!(&buf, b"{}\r\n");
        assert!(!frame(&mut input, &mut buf).unwrap());
    }

    #[test]
    fn ids_and_arguments_keep_their_types() {
        let request: Request = serde_json::from_str(r#"{"jsonrpc":"2.0","id":"42","method":"tools/call","params":{"name":"test","arguments":{"f":false,"z":0,"n":null}}}"#).unwrap();
        assert_ne!(request.id, Some(Id::Number(42)));
        let call: Call = serde_json::from_str(request.params.unwrap().get()).unwrap();
        assert_eq!(call.arguments.get(), r#"{"f":false,"z":0,"n":null}"#);
        let empty: Call = serde_json::from_str(r#"{"name":"test"}"#).unwrap();
        assert_eq!(empty.arguments.get(), "{}");
    }
}
