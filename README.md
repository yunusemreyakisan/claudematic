<p align="center">
  <img src="docs/images/icon.png" alt="" height="160">
</p>

<h1 align="center">Claudematic</h1>

<p align="center">
  A lightweight macOS menu bar app that shows your remaining Claude usage at a glance.
</p>

<p align="center">
  <a href="https://github.com/yunusemreyakisan/claudematic/releases/latest"><img alt="Download for Mac" src="docs/images/download.svg" height="44"></a>
</p>

<p align="center">
  <sub>macOS 14 or later · Apple silicon and Intel</sub>
</p>

<br>

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/images/hero-dark.png">
  <img alt="The menu bar gauge and its window in two states: 72% remaining and 18% remaining" src="docs/images/hero-light.png">
</picture>

<br>
<br>

<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="docs/images/gauge-dark.png">
    <img alt="Gauge icon whose needle moves with the remaining limit" src="docs/images/gauge-light.png" height="72">
  </picture>
</p>

<p align="center">
  <strong>At a glance.</strong> The needle and percentage in the menu bar show what is left of your 5-hour limit.<br>
  <strong>One click.</strong> Open a large gauge, with your weekly limit and reset times below it.<br>
  <strong>In time.</strong> It turns orange when your limit runs low and red when it is nearly gone.<br>
  <strong>Quietly.</strong> It refreshes every 5 minutes without using any of your limit.
</p>

<br>

## Installation

Requires [Claude Code](https://code.claude.com/docs/en/setup) and a plan with usage limits, such as Pro or Max. The app is available in English and Turkish and follows your Mac's language.

```sh
brew install --cask yunusemreyakisan/tap/claudematic
```

Or install it manually:

1. Download the [latest release](https://github.com/yunusemreyakisan/claudematic/releases/latest) and move **Claudematic** to your **Applications** folder.
2. Open it. If macOS blocks it, go to **System Settings → Privacy & Security** and click **Open Anyway**.
3. If the menu bar shows **Sign in**, click it and finish signing in from your browser.

<sub>Claudematic never sees your password or session token. It asks the <code>claude</code> command on your Mac for your usage. It starts when you log in, and you can turn that off in Login Items.</sub>

<details>
<summary>Build from source</summary>

```sh
git clone https://github.com/yunusemreyakisan/claudematic && cd claudematic
swift test
./build.sh
```

Requires Xcode. The app is created at `build/Claudematic.app`.

</details>

<p align="center">
  <sub><a href="LICENSE">MIT License</a> · A personal project, not affiliated with Anthropic.</sub>
</p>
