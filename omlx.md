# macOS GPU Memory Limit

Manually adjust GPU wired memory for running local LLMs with MLX, oMLX or Ollama.

## Enable — 13 GiB limit

```bash
sudo sysctl iogpu.wired_limit_mb=13312
```

## Disable — restore macOS default

```bash
sudo sysctl iogpu.wired_limit_mb=0
```

## Check current limit

```bash
sysctl iogpu.wired_limit_mb
```

## Notes

- `0` means macOS manages the limit automatically.
- `13312` sets the limit to 13 GiB.
- Memory is not allocated immediately.
- Changes reset after reboot.
- Higher limits can cause memory pressure, excessive swapping and system freezes.
- Restore the default when finished running large models.
