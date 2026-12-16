# Running the Simulator on Windows (M45)

The `Simulator` command-line target and the `GameCore` tests build on Windows. The iOS app still needs a Mac. Run every command below in PowerShell, from the repository root.

## 1. Install

1. Install Git for Windows, and clone the repository.
2. Install Swift **6.2 or newer** by following the Windows steps on swift.org (Install, then Windows). They install the Visual Studio C++ build tools and the Windows SDK that Swift needs, then the Swift toolchain.
3. Check the **Windows SDK** is there: the folder `C:\Program Files (x86)\Windows Kits\10\Include` must exist. Visual Studio's C++ tools alone are not enough; without the SDK the build stops at once with `'stdlib.h' file not found`. To add it, run this (it asks for admin rights; the installer quits with code 5007 if it is not elevated):

   ```powershell
   Start-Process -Verb RunAs -Wait "${env:ProgramFiles(x86)}\Microsoft Visual Studio\Installer\setup.exe" -ArgumentList 'modify --installPath "C:\Program Files\Microsoft Visual Studio\2022\Community" --add Microsoft.VisualStudio.Component.Windows11SDK.22621 --passive'
   ```

4. Open a new PowerShell window and check that `swift --version` prints 6.2 or newer.

## 2. Build and test

```powershell
git checkout main
swift build -c release
swift test
```

`swift test` should end with `Executed 399 tests, with 0 failures` (the count grows as tests are added).

## 3. Check the results match the Mac

The same seed, content and Play Style must give the same Run on every computer. `docs/simulator/fingerprint-mac.txt` is what a Mac prints for this commit. It changes whenever the content or the rules change, so compare it only on the commit that recorded it.

```powershell
.build\release\Simulator.exe --fingerprint --path all --style all --runs 20 |
    Where-Object { $_ -ne '' -and $_ -notmatch '^Simulated in' } |
    Set-Content fingerprint-windows.txt
$a = Get-Content docs\simulator\fingerprint-mac.txt
$b = Get-Content fingerprint-windows.txt
if (($a -join "`n") -ceq ($b -join "`n")) { "match" } else {
    for ($i = 0; $i -lt [Math]::Max($a.Count, $b.Count); $i++) {
        if ($a[$i] -cne $b[$i]) { "first difference, line $($i + 1):"; "mac:     $($a[$i])"; "windows: $($b[$i])"; break }
    }
}
```

It should print `match`. If it does not, stop and send the first difference to the developer before changing anything (GDD 14z, M45).

Learned Expert (GDD 14aa, M46 step 3) plays a network in floating point, so check it too. It uses the small test network, and each line ends with a digest of every score the network gave. Observation version 2 (M46 step 4) was recorded on Windows first, so `docs/simulator/fingerprint-learned-windows.txt` is the reference until a Mac has matched it and saved its own as `fingerprint-learned-mac.txt` (on a Mac, run the same command with `.build/release/Simulator` and compare against the Windows file):

```powershell
.build\release\Simulator.exe --fingerprint --path all --style learned-expert --runs 20 --weights Tests\GameCoreTests\Fixtures\learned-tiny.json |
    Where-Object { $_ -ne '' -and $_ -notmatch '^Simulated in' } |
    Set-Content fingerprint-learned-here.txt
$a = Get-Content docs\simulator\fingerprint-learned-windows.txt
$b = Get-Content fingerprint-learned-here.txt
if (($a -join "`n") -ceq ($b -join "`n")) { "match" } else {
    for ($i = 0; $i -lt [Math]::Max($a.Count, $b.Count); $i++) {
        if ($a[$i] -cne $b[$i]) { "first difference, line $($i + 1):"; "recorded: $($a[$i])"; "here:     $($b[$i])"; break }
    }
}
```

## 4. Run a sweep

```powershell
.build\release\Simulator.exe --path all --style expert --runs 300
.build\release\Simulator.exe --path all --style novice --runs 300
```

Each prints a table of win rates and ends with `Simulated in ...`. On the developer's PC (Ryzen 7 9800X3D, 16 logical cores) the Expert sweep takes about **63 s** and the Novice sweep about **10 s**, so both take about 73 s against about 10 minutes on an M2 (2026-12-05). On Windows `--jobs` defaults to every logical core. On a Mac it defaults to the performance cores. The table is the same for any `--jobs`.

Other options are listed at the top of `Sources/Simulator/main.swift`. Paths such as `--content C:\path\to\Content` work.
