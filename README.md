# SillyTavern in a VM

## Preamble

I wanted to try SillyTavern on my PC for the first time, but it requires NodeJS, which I did not want on my desktop machine, the solution? Install it inside of a virtual machine instead!

I could have used any Linux distro installation media to get a VM up and running after manual installation, but I'm too lazy to do even that much! It's the 21st century! There has to be a better way to do this!

I preferred to use ready made VM images, luckily, Arch has ready made VM images in basic and cloud variants, the basic ones have default credentials that you can use to log in right away, the cloud variants are ones that you need to configure using cloud-init which was a bit more involved, but with a bit of learning, I could use just about any distro's cloud image offerings to get a VM up and running in no time!

I eventually made my way over to the Alpine Linux downloads page, it's a very lean and lightweight distro I like to use whenever possible for this kind of thing, I grabbed their latest cloud image for UEFI, x86_64, virtualized, using Tiny Cloud for bootstrapping the OS and NoCloud as the cloud provider.

I was very new to using cloud images from Linux distros, in order to get this to work, I needed various tools to get going, I needed to learn QEMU command line parameters to boot from the image and have a performant VM running, I needed to learn how to write my own cloud-init config from scratch, I needed to somehow provide this config to the VM on the very first boot, ideally the cloud-init config would also automate the process of setting up the SillyTavern frontend for me and get it to launch on every boot with OpenRC init scripts, and I needed some way to be able to communicate with the VM through my host for SSH access as well as using the frontend on my web browser, and I wanted to give the frontend access to the running inference software on my host, it's a lot to take in!

## Noteworthy

Here are some findings that I thought were of particular interest:

1. Using `-smbios type=1,serial=ds=nocloud;s=http://10.0.2.2:8888/` as arguments to QEMU allows cloud-init in the guest to fetch configuration data from an HTTP server running on the host at port 8888, `10.0.2.2` is a QEMU specific IP that points to the host's loopback interface.

2. Using `-nic user,hostfwd=tcp::22222-:22` as arguments to QEMU forwards port 22222 on your host machine to port 22 in the VM, typically allowing you to connect to the VM over SSH, assuming the VM runs an SSH server on its own port 22, now reachable via port 22222 on your host.

3. Using `LocalForward 127.0.0.1:8000 127.0.0.1:8000` in your SSH config for this VM tells SSH to forward port 8000 on your host loopback interface to port 8000 in your VM's loopback interface, since SillyTavern in the VM binds to `0.0.0.0:8000` by default, you can then access the SillyTavern frontend via a browser on your host, encrypted using the SSH tunnel, this requires the SSH server to set `AllowTcpForwarding` to either `yes` or `local`.

4. Using `RemoteForward 127.0.0.1:8080 127.0.0.1:8080` in your SSH config for this VM does something similar in reverse, port 8080 from the VM goes to port 8080 on your host, SillyTavern can then use the VM's own loopback interface to communicate to `llama-server` on the host, enabling bidirectional SSH encryption, this requires the SSH server to set `AllowTcpForwarding` to either `yes` or `remote`, optional, since `http://10.0.2.2:8080` already allows this communication, albeit unencrypted.

5. In a systemd service, `ImportCredential=`, `LoadCredential=`, `LoadCredentialEncrypted=`, `SetCredential=`, `SetCredentialEncrypted=` can be used to provide the service with credential files in a service-specific runtime directory only while the service runs, a good way to securely provide a private key/certificate for TLS, or API keys for `llama-server`.

## Software used

- [QEMU](https://www.qemu.org/): Launch the VM
- [Alpine Linux](https://alpinelinux.org/): OS to host the frontend
- [OpenRC](https://wiki.gentoo.org/wiki/OpenRC): Service management in Alpine Linux
- [SillyTavern](https://sillytavern.app/): The frontend
- [cloud-init](https://cloud-init.io/): To provision the VM on first boot
- [OpenSSH](https://www.openssh.org/): Remote management of the VM
- [llama.cpp](https://llama.app/): LLM inference software
- [systemd](https://systemd.io/): Service management

## Steps

WIP

## Config files

- `Projects/QEMU/sillytavern.sh`
    - A bash script that launches the virtual machine from which SillyTavern is to be installed and launched
    - Only the frontend will run in this VM, so it doesn't need a lot of CPU cores or memory
- `Projects/cloud-init/SillyTavern/user-data`
    - The config for cloud-init that the VM will read on first boot
    - Updates the system, installs dependencies, writes important system files, adds SSH public keys, sets up SillyTavern to launch on boot automatically
- `.ssh/config`
    - My OpenSSH client config, has my preferred global defaults and enables the use of drop-in configs at `~/.ssh/config.d/*.conf`
- `.ssh/config.d/sillytavern.conf`
    - My OpenSSH client drop-in config for connecting to the VM running the SillyTavern frontend
    - Uses bidirectional SSH tunneling to encrypt communications between host and the frontend in the VM
    - Allows access to the frontend via a web browser on the host machine
- `.config/systemd/user/llama-server@.service`
    - My systemd service template that launches `llama-server` on a port specified by the parameter passed to the service
    - This is a service managed by the user's service manager, not the system service manager
- `.cache/llama.cpp/config.ini`
    - My model preset config `llama-server`, tells it where to find and pull models from HuggingFace, and parameters for each model
