# Solis 4.1.3 Alpha · AfterGlow 1.02 Community

| Download | Contents |
| --- | --- |
| [Complete system · 完整套件](https://github.com/ViVtor666/Solis-V12/releases/download/v4.1.3-alpha/Solis-AfterGlow-V12-4.1.3-Alpha-1.02.zip) | Solis 4.1.3 Alpha + AfterGlow 1.02 Community |
| [Solis only · 儀表與 SIM](https://github.com/ViVtor666/Solis-V12/releases/download/v4.1.3-alpha/Solis-V12-v4.1.3-Alpha.zip) | Dashboard, SIM, audio and 12 themes |
| [AfterGlow only · 機上模擬器](https://github.com/ViVtor666/Solis-V12/releases/download/v4.1.3-alpha/AfterGlow-Simulator-V12-v1.02-Community-Guide-4.1.3-Alpha.zip) | AfterGlow 1.02 Community + illustrated guide |

Choose one package above or visit the [4.1.3 Alpha release](https://github.com/ViVtor666/Solis-V12/releases/tag/v4.1.3-alpha). Extract it and open `COPY`. See [Installation](../README.md#installation) or [快速安裝](../README.md#快速安裝).

## Verify downloads

Save the release [SHA256SUMS](https://github.com/ViVtor666/Solis-V12/releases/download/v4.1.3-alpha/SHA256SUMS) beside your ZIP. Compare your ZIP's SHA-256 digest with the line for that filename. On macOS run `shasum -a 256 filename.zip`. On Linux run `sha256sum filename.zip`. Replace `filename.zip` with the downloaded filename.

The two Solis packages also include `FILES.sha256` for checking the extracted files. The [older checksum list](SHA256SUMS) covers ZIPs stored directly in this directory.

To rebuild this release, check out `v4.1.3-alpha` and run `python3 release.py`. The ZIPs and their local checksums will appear in `dist/`.
