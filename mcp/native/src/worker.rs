use super::{error, frame, reply, Id};
use serde_json::value::RawValue;
use std::{
    collections::HashMap,
    io::{self, BufReader, BufWriter, Write},
    path::Path,
    process::{Child, ChildStdin, ChildStdout, Command, Stdio},
    sync::{Arc, Mutex},
    thread,
    time::{Duration, Instant},
};

const MAX_PENDING: usize = 128;

#[derive(Default)]
struct State {
    requests: HashMap<u64, Id>,
    stopped: bool,
}

pub struct Worker {
    child: Child,
    input: Option<BufWriter<ChildStdin>>,
    next: u64,
    state: Arc<Mutex<State>>,
}

impl Worker {
    pub fn start(node: &Path, script: &Path) -> io::Result<Self> {
        if !script.is_file() {
            return Err(io::Error::new(
                io::ErrorKind::NotFound,
                "Missing Dex tool worker. Rebuild with npm run build.",
            ));
        }
        let mut command = Command::new(node);
        #[cfg(windows)]
        {
            use std::os::windows::process::CommandExt;
            command.creation_flags(0x08000000); // CREATE_NO_WINDOW
        }
        let mut child = command
            .arg(script)
            .stdin(Stdio::piped())
            .stdout(Stdio::piped())
            .stderr(Stdio::inherit())
            .spawn()?;
        let input = child.stdin.take().unwrap();
        let output = child.stdout.take().unwrap();
        let state = Arc::new(Mutex::new(State::default()));
        let monitor = Arc::clone(&state);
        thread::spawn(move || {
            let result = read_results(output, &monitor);
            let pending = {
                let mut state = monitor.lock().unwrap();
                state.stopped = true;
                std::mem::take(&mut state.requests)
            };
            if result.is_err() || !pending.is_empty() {
                eprintln!("[Dex MCP] Tool worker stopped unexpectedly.");
            }
            for id in pending.values() {
                let _ = error(
                    Some(id),
                    -32603,
                    "Tool worker stopped. Outcome unknown. Do not retry automatically.",
                );
            }
        });
        Ok(Self {
            child,
            input: Some(BufWriter::new(input)),
            next: 0,
            state,
        })
    }

    pub fn pending(&self, id: &Id) -> bool {
        self.state
            .lock()
            .unwrap()
            .requests
            .values()
            .any(|other| other == id)
    }

    pub fn call(&mut self, id: Id, name: &str, args: &str) -> io::Result<()> {
        self.next += 1;
        {
            let mut state = self.state.lock().unwrap();
            if state.stopped {
                return error(
                    Some(&id),
                    -32603,
                    "Tool worker unavailable. Restart Dex MCP.",
                );
            }
            if state.requests.len() >= MAX_PENDING {
                return error(Some(&id), -32000, "Too many outstanding tool requests");
            }
            state.requests.insert(self.next, id);
        }
        let input = self.input.as_mut().unwrap();
        write!(input, "[{},", self.next)?;
        serde_json::to_writer(&mut *input, name)?;
        writeln!(input, ",{args}]")?;
        input.flush()
    }

    pub fn cancel(&mut self, id: &Id) -> io::Result<()> {
        let key = {
            let mut state = self.state.lock().unwrap();
            let Some(key) = state
                .requests
                .iter()
                .find_map(|(&key, other)| (other == id).then_some(key))
            else {
                return Ok(());
            };
            state.requests.remove(&key);
            key
        };
        let input = self.input.as_mut().unwrap();
        writeln!(input, "{key}")?;
        input.flush()
    }
}

fn read_results(output: ChildStdout, state: &Mutex<State>) -> io::Result<()> {
    let mut reader = BufReader::with_capacity(64 * 1024, output);
    let mut line = Vec::new();
    while frame(&mut reader, &mut line)? {
        let Some(tab) = line.iter().position(|b| *b == b'\t') else {
            return Err(io::Error::new(
                io::ErrorKind::InvalidData,
                "Bad worker frame",
            ));
        };
        let key: u64 = serde_json::from_slice(&line[..tab])?;
        let payload: &RawValue = serde_json::from_slice(&line[tab + 1..])?;
        let id = state.lock().unwrap().requests.remove(&key);
        if let Some(id) = id {
            reply(&id, payload.get().as_bytes())?;
        }
    }
    Ok(())
}

impl Drop for Worker {
    fn drop(&mut self) {
        self.input.take();
        let until = Instant::now() + Duration::from_secs(2);
        while Instant::now() < until {
            if let Ok(Some(_)) = self.child.try_wait() {
                return;
            }
            thread::sleep(Duration::from_millis(10));
        }
        let _ = self.child.kill();
        let _ = self.child.wait();
    }
}
