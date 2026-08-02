# Windows Inventory Portable

Portable generator for Windows machine inventory (hardware + firmware), including sale-ready descriptions in PT-BR and EN.

## Author
- Name: Guilherme Pinheiro
- GitHub: https://github.com/GuilhermeP96
- Email: guilherme.a01@outlook.com

## Contact
- Website: https://gp96.com.br

## Features
- PowerShell backend with batch orchestrator.
- Auto mode and WinPE-compatible mode.
- Optional CPU-Z collector (portable binary in tools/cpuz).
- BGInfo detection with silent-run fallback.
- Canonical JSON output + offline HTML dashboard.
- Sale text generation (PT-BR, EN) + Markdown spec sheet.
- UTF-8 authoring with Windows-friendly execution behavior.

## Quick Start
1. Put optional binaries in:
   - tools/cpuz (cpuz64.exe or cpuz.exe)
   - tools/bginfo (Bginfo64.exe/Bginfo.exe and optional .bgi)
2. Run: run.bat
3. Choose option 1 (all)

## Command Line
- run.bat all
- run.bat setup
- run.bat collect
- run.bat winpe
- run.bat normalize
- run.bat sales
- run.bat diagnose
- run.bat web

## Outputs
- output/inventory.raw.json
- output/inventory.latest.json
- output/inventory.latest.js
- output/sale_description.pt-BR.txt
- output/sale_description.en.txt
- output/spec_sheet.md

## WinPE / Installation Media
- Use run_winpe.cmd or run.bat winpe.
- Collector prioritizes built-in commands (systeminfo/wmic if available).
- CPU-Z is skipped by default in WinPE mode.

## Charset Notes
- Source files are UTF-8.
- Batch tries to switch console to UTF-8 with chcp 65001.
- Generated files are UTF-8 (with BOM for text/json outputs).

## Portable Use (USB)
Copy the entire folder to USB and execute run.bat from there.

## Publish as Public GitHub Repository
1. Create a new public repository on GitHub (suggested name: `win-inventory-portable`).
2. Initialize and push this directory:
   - `git init`
   - `git add .`
   - `git commit -m "Initial public release"`
   - `git branch -M main`
   - `git remote add origin https://github.com/GuilhermeP96/win-inventory-portable.git`
   - `git push -u origin main`
3. Confirm repository visibility is set to Public.

## License
This project is licensed under the MIT License. See the `LICENSE` file for details.
