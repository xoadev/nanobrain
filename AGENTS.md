# AGENTS.md

XOA's shared rules come with the `xoa` plugin of `xoadev/xoa-agents` (`XOA_RULES` is `oss` in
`.claude/settings.json`); what follows is this repository's own, and prevails where it is more
specific.

## 1. What NanoBrain is

Container images and articles that turn an NVIDIA Jetson Orin Nano into the local brain of a
Home Assistant home: hearing, speaking, understanding and seeing, with no cloud. The
[README](README.md) is the overview; each image's `README.md` is its reference.

**Stage: in testing, no users yet.** Published tags may still be withdrawn; once a tag is pulled by
people outside XOA, what is published only grows.

## 2. Tone

The repository teaches. A reader who knows Docker but has never touched a Jetson should finish a
README or an article knowing **why** each decision was taken, not only what to type.

- Lead with the outcome, then the reason, then the command. Explain a term the first time it
  appears (Wyoming, L4T, int8) in half a sentence, or link to where it is explained.
- **Every figure carries its context**: date, hardware, image version and how it was measured, so
  anyone can repeat it. An estimate says it is one.
- Nothing about a particular home: no IPs, entity names, secrets or private repositories. Examples
  use `homeassistant.local` and the defaults.

## 3. Images

- One folder per image in `images/<name>/`: `Dockerfile`, its locks, `check.py` and `README.md`.
- **Each image has its own version, from convco**: the conventional commits that touched
  `images/<name>/` since its last tag `<name>-vX.Y.Z` say the next one (`feat` minor, `fix` patch,
  `!` major), and every push to `main` that touches it rewrites its draft (`release-draft.yaml`).
  Run by hand from `main`, `release.yaml` publishes each image with a draft, or the one named,
  through xoa-base's release workflow: `make release-image` builds and checks it on GitHub's arm64
  runner, then it goes to `ghcr.io/xoadev/nanobrain/<name>:X.Y.Z`, attested, and the draft is
  published; a published tag is never rewritten. So the pull request's title, the squash commit, is
  what versions the image: `fix(wyoming-whisper-gpu): …` for a new lock, `feat(…)` for a new
  capability, and a type that does not release (`docs`, `chore`) only for what does not change the
  image.
- **`check.py` runs inside the image, with no GPU**, and does what each real request does (Whisper
  decodes a WAV). A server that starts is not enough: a health check does not exercise the code
  path that breaks.
- **An image is added only when no maintained one serves.** What a project already publishes for
  the Jetson (Ollama, Piper) is documented, not rebuilt.
- Bases pinned by digest; Python dependencies locked with hashes (`uv pip compile
  --generate-hashes`, a week back) and installed with `--only-binary :all:`.
- Compiling CUDA needs `nvcc`, not a GPU: images build on GitHub's `ubuntu-24.04-arm` runners. Only
  the Jetson can tell whether they run on its GPU; say so when a change has not been tried there.

## 4. Articles

One per decision in [`docs/`](docs/), listed in its [README](docs/README.md). Written from what was
measured, with the numbers in a table and how to repeat them.
