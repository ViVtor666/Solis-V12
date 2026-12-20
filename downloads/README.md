# Solis 4.1.3 Alpha · AfterGlow 1.02 Community

| Download | Contents |
| --- | --- |
| [Complete system · 完整套件](https://github.com/ViVtor666/Solis-V12/archive/refs/heads/4.1.3-Alpha-AfterGlow-1.02.zip) | Solis 4.1.3 Alpha + AfterGlow 1.02 Community |
| [Solis only · 儀表與 SIM](https://github.com/ViVtor666/Solis-V12/archive/refs/heads/4.1.3-Alpha.zip) | Dashboard, SIM, audio and 12 themes |
| [AfterGlow only · 機上模擬器](https://github.com/ViVtor666/Solis-V12/raw/refs/heads/main/downloads/AfterGlow-Simulator-V12-v1.02-Community-Guide-4.1.3-Alpha.zip) | AfterGlow 1.02 Community + illustrated guide |

Extract one ZIP and open the folder containing `COPY`. See the [installation guide](../README.md#installation) or [快速安裝](../README.md#快速安裝).

## Verify downloads

GitHub builds the two Solis ZIPs from versioned branches. Each contains a `FILES.sha256` list for the extracted files. From the folder containing `COPY`, run `shasum -a 256 -c FILES.sha256` on macOS or `sha256sum -c FILES.sha256` on Linux.

For the standalone AfterGlow archive and previous releases, compare the ZIP's SHA-256 digest with its entry in [SHA256SUMS](SHA256SUMS).

The repository's `python3 release.py` builds the same package contents locally under `dist/`. The locally generated ZIP checksums apply to those local archives.
