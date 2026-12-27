# FsServerMon

An application I built to monitor my home server *(Debian)* from my Amazon FireTV Sticks *(Android 5, Lollipop)* and smart TVs. The app currently features a status-indicator for the server and a one-press shutdown button to turn the server off.

- `app/` is the Android app.
- `server/agent.py` is a small HTTP service (daemon) installed on the server.

---

## 1. Server

Install `agent.py` on the server:

``` bash
# If the repo is cloned on the server
sudo sh server/install.sh

# Or execute remotely: scp/ssh
scp -r server user@SERVER:fsservermon
ssh -t user@SERVER "sudo sh fsservermon/install.sh"
```

> **Note**: Write down the **TOKEN** printed by the install script! This token must be inputted on the TV to authenticate HTTP requests with the server. If you run a firewall, allow the port from the LAN only: `sudo ufw allow from 192.168.1.0/24 to any port 8765 proto tcp` (use your subnet).

---

## 2. Build the APK

The APK is built using an executable **Docker** container; make sure **Docker** is installed on your machine, and then run the build script:

``` bash
# Linux/Mac
chmod +x build.sh
./build.sh

# Windows
build.bat
```

---

## 3. Deploy

On the TV, enable Developer options, then network (ADB over network) debugging; note down the device's IP address. To build `FsServerMon.apk` and deploy it onto the device in one step, pass the device's IP address as the first argument to the build script.

``` bash
./build.sh 192.168.255.255 # Your device's IP here...
```

---

## 4. Usage

- On the TV, enter the host name/IP, port (8765) and the unique token, then Save.
- Server status refreshes every 5 seconds.
- The shutdown button acts immediately, with no confirmation.

---

## Notes

- *"Offline"* means the agent is unreachable: powered off, network fault or service down.
- Traffic is plain HTTP, so someone sniffing your LAN could read the token. **Never port-forward it!**
- The agent/daemon runs as root so that it can power off.
- Logs: `journalctl -u fsservermon`.
- Change port: add `PORT=...` to /etc/fsservermon.env.
- Remove: `sudo systemctl disable --now fsservermon`

---

## License

FsServerMon is licensed under the MIT License. See [LICENSE](LICENSE).

``` text
Copyright (c) 2026 Adam Foflonker

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.
```
