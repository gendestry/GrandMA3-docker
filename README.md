# grandMA3 onPC in Docker (Linux)

Runs grandMA3 onPC 2.5.1.1 on Linux in a Docker container, with the window shown on your desktop.

MA Lighting doesn't make an onPC version for Linux. This uses the Linux software from their console update package (the "stick"), the same way [routmoute/grandMA3-linux-installer](https://github.com/routmoute/grandMA3-linux-installer) does.

## Requirements

- Linux with an X11 or Xwayland display (tested on NixOS with Hyprland and with GNOME).
- A GPU with Vulkan 1.3 (tested: NVIDIA RTX 3080, Intel UHD Graphics on a Comet Lake laptop).
- Docker with Compose.
- [MA's onPC system requirements](https://help2.malighting.com/Page/grandMA3/onpc_system_requirements/en/).

### GPU

- **Intel or AMD:** nothing to set up. The container gets `/dev/dri` and uses Mesa's Vulkan drivers from the image.
- **NVIDIA (proprietary driver):** install the NVIDIA container toolkit with CDI, so `docker run --device nvidia.com/gpu=all` works. On NixOS: `hardware.nvidia-container-toolkit.enable = true;`. Then create a `.env` file next to `docker-compose.yml`:
  ```
  GMA3_GPU=nvidia.com/gpu=all
  ```

### Display and user

The container draws on your desktop's display (`$DISPLAY`, `:0` if unset). It finds the display's auth file on its own for GNOME, KDE and plain X11 (`$XAUTHORITY`); Hyprland and similar don't need one.

If your user ID isn't `1000` (check with `id -u`), add it to `.env`:

```
HOST_UID=1001
```

## Where to put the grandMA3 files

The grandMA3 software isn't in this repository. You download it from MA yourself:

1. Download the grandMA3 console software for version **2.5.1.1** from the [MA Lighting downloads page](https://www.malighting.com/downloads/products/grandma3/). It's the update package for consoles, named `grandMA3_stick_v2.5.1.1.zip`.
2. Unzip it into this folder, so it becomes a folder called `grandMA3_stick_v2.5.1.1`:
   ```sh
   unzip grandMA3_stick_v2.5.1.1.zip -d grandMA3_stick_v2.5.1.1
   ```

The folder must look like this:

```
.
├── Dockerfile
├── docker-compose.yml
└── grandMA3_stick_v2.5.1.1/
    ├── EFI/                              (not used)
    └── ma/
        ├── release_stick_v2.5.1.1.xml    (says which zips to install where)
        ├── grandMA3_console_v2.5.1.1_*.zip
        ├── grandMA3_resource_v2.5.1.1_*.zip
        └── ... (the other zips)
```

The build only reads the `ma/` folder, and only the packages for x64 grandMA3 (it skips the kernel, ARM and grandMA2 packages).

## Run

```sh
docker compose up -d
```

The first run builds the image, which takes a few minutes. After that, `docker compose up -d` starts gma3 and `docker compose down` stops it.

Before starting it:

- **Close any other gma3 on this machine.** Only one can run at a time; a second one quits right after starting.
- **Save your show before stopping the container.** `docker compose down` doesn't save it for you.

To check the running version, type `Version` in the gma3 command line.

## Your data

Shows, settings and user profiles are kept in `./data`, outside the container. They survive restarts and rebuilds.

| Folder | What it holds |
|---|---|
| `data/shows` | Show files |
| `data/backups` | Show backups |
| `data/psr` | PSR (partial show read) files |
| `data/gma3_library` | User profiles, fixture types, plugins (`datapools/plugins`) |
| `data/onpc` | Station settings |

The files are owned by root, because gma3 runs as root in the container. Use `sudo` to edit them from your own user.

## Updating to a new grandMA3 version

1. Download the new stick package and unzip it next to the old one, as above.
2. Change the version numbers:
   - `Dockerfile`: `FULLVERSION` (e.g. `2.5.1.1`) and `VERSION` (e.g. `2.5.1`, the first three parts).
   - `docker-compose.yml`: the `gma3_2.5.1` paths under `volumes:`, the `image:` tag (in both services).
3. Rebuild and start it:
   ```sh
   docker compose up -d --build
   ```

Your shows in `data/shows` stay where they are.

## What's in the setup, and why

- **Host network:** MA-Net3 (sessions with other consoles) and Art-Net/sACN output need it. Anything gma3 listens on is on the host's ports, e.g. the GMA3MCP plugin's bridge on `127.0.0.1:9200`.
- **`xhost` service:** gma3 runs as root, and the display only trusts your desktop user. This short-lived service runs as your user (with your display's auth file, if there is one) and allows root to draw windows, before gma3 starts.
- **Realtime scheduling (`SYS_NICE`, `rtprio`):** gma3 starts some of its tasks at realtime priority. Without it, mouse and keyboard input don't work, and the left control bar and the encoder bar are missing (the log shows `Task Noname not spawned (1)`).
- **NVIDIA Vulkan ICD file in the image:** some NVIDIA container setups (e.g. NixOS) pass in the driver but not the file that tells Vulkan where it is. On other GPUs Vulkan skips it.
- **Debian 13:** grandMA3 2.5 needs glibc 2.38 or newer, which Debian 12 doesn't have.

## Known limitations

- The web remote doesn't start. Its `web_daemon` needs `libprocps.so.8`, which Debian 13 no longer ships.
- gma3 shows "This application is running RECOVERY mode". It runs as a console in recovery mode (the `Version` command shows host type `Console`, sub type `Recovery`). Everything else works.
- `nmcli: command not found`, `/dev/tpm0` and ALSA messages in the log are expected. gma3 can't manage the network or sound inside the container.

## Thanks

To johnsudaar and the [audiofanzine forum thread](https://fr.audiofanzine.com/controleur-d-eclairage-informati/ma-lighting/grandma-onpc/forums/t.706000,grandma3-il-est-possible-de-le-faire-tourner-sur-linux.html) that worked out how to run grandMA3 on Linux, and to routmoute's installer, whose install steps the `Dockerfile` follows.
