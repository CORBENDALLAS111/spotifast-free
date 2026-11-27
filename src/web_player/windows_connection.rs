pub(crate) fn authenticate(stream: &mut std::net::TcpStream, token: &str) -> std::io::Result<()> {
    use std::io::{Error, ErrorKind, Read};
    use std::time::Duration;

    // Winsock's accepted socket inherits the listener's nonblocking mode.
    // Both the handshake and the reader thread need blocking reads.
    stream.set_nonblocking(false)?;
    stream.set_read_timeout(Some(Duration::from_secs(1)))?;
    let mut received = [0; 32];
    stream.read_exact(&mut received)?;
    if received != token.as_bytes() {
        return Err(Error::new(
            ErrorKind::PermissionDenied,
            "invalid helper token",
        ));
    }
    stream.set_read_timeout(None)?;
    stream.set_write_timeout(Some(Duration::from_secs(2)))
}

#[cfg(test)]
mod tests {
    use super::*;
    use std::io::{BufRead, BufReader, Write};

    #[test]
    fn windows_helper_reads_delayed_handshake_and_events() {
        use std::net::{Ipv4Addr, TcpListener, TcpStream};
        use std::time::Duration;

        let listener = TcpListener::bind((Ipv4Addr::LOCALHOST, 0)).unwrap();
        listener.set_nonblocking(true).unwrap();
        let mut client = TcpStream::connect(listener.local_addr().unwrap()).unwrap();
        let (mut stream, _) = listener.accept().unwrap();
        let token = "0123456789abcdef0123456789abcdef";
        let sender = std::thread::spawn(move || {
            std::thread::sleep(Duration::from_millis(50));
            client.write_all(token.as_bytes()).unwrap();
            std::thread::sleep(Duration::from_millis(50));
            writeln!(client, "{{\"event\":\"ready\"}}").unwrap();
        });

        authenticate(&mut stream, token).unwrap();
        let mut ready = String::new();
        BufReader::new(stream).read_line(&mut ready).unwrap();
        assert_eq!(ready.trim_end(), r#"{"event":"ready"}"#);
        sender.join().unwrap();
    }
}
