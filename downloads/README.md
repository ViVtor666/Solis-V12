# Solis 4.3.1 Alpha · AfterGlow 1.12 Alpha Community

| Package | Includes |
| --- | --- |
| **[Complete system · 完整套件](https://github.com/ViVtor666/Solis-V12/releases/download/v4.3.1-alpha/Solis-AfterGlow-V12-4.3.1-Alpha-1.12.zip)** | Both widgets, artwork, sounds and the illustrated guide |
| [Solis only · 儀表與 SIM](https://github.com/ViVtor666/Solis-V12/releases/download/v4.3.1-alpha/Solis-V12-v4.3.1-Alpha.zip) | Solis 4.3.1 Alpha · flight instruments, ground tools and 12 themes |
| [AfterGlow only · 遙控器模擬器](https://github.com/ViVtor666/Solis-V12/releases/download/v4.3.1-alpha/AfterGlow-Simulator-V12-v1.12-Community.zip) | AfterGlow 1.12 Alpha · Community controls, Meridian and South Works |

[Release notes](https://github.com/ViVtor666/Solis-V12/releases/tag/v4.3.1-alpha) · [SHA-256](https://github.com/ViVtor666/Solis-V12/releases/download/v4.3.1-alpha/SHA256SUMS)

Choose one ZIP. Extract it and open `COPY`. See [Installation](../README.md#installation) or [快速安裝](../README.md#快速安裝).

## Verify downloads

Save the release [SHA256SUMS](https://github.com/ViVtor666/Solis-V12/releases/download/v4.3.1-alpha/SHA256SUMS) beside your ZIP. Compare your ZIP's SHA-256 digest with the line for that filename. On macOS run `shasum -a 256 filename.zip`. On Linux run `sha256sum filename.zip`. Replace `filename.zip` with the downloaded filename.

All three packages also include `FILES.sha256` for checking the extracted files. The [older checksum list](SHA256SUMS) covers ZIPs stored directly in this directory.

To rebuild this release, check out `v4.3.1-alpha` and run `python3 release.py`. The ZIPs and their local checksums will appear in `dist/`.
