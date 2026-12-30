# dotfiles

My configuration for niri on CachyOS, shared between machines (`shared`) and for each one (`hosts`).

## Setup

[mshell](https://github.com/martasskv5/mshell) does the work. On a fresh Arch:

```sh
curl -fsSLO https://github.com/martasskv5/mshell/releases/latest/download/install.sh
sh install.sh
~/.cargo/bin/mshell bootstrap
```

And later:

- `mshell link` links everything to where the programs look for it.
- `mshell collect` shows which configuration is missing here, `mshell collect go` copies it.
- `mshell packages` compares the installed packages with `packages/shared.txt` and `packages/<hostname>.txt`.
  `mshell install` and `mshell remove` (`i` and `r` in the shell) keep these lists; `-s` is for all devices.

`mshell.json` holds what `collect` leaves out, and the services and other repositories that `bootstrap` sets up.

## License

[GPL-3.0](LICENSE), except files that name another license. Many of the scripts and the waybar and rofi
files come from [JaKooLit's Hyprland-Dots](https://github.com/JaKooLit/Hyprland-Dots), also GPL-3.0.
