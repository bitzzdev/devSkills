# Select a model provider

Run `./install.sh --provider openrouter` from the checkout, then start a new
Codex session. The selected provider is saved in the active `config.toml`
and retained by ordinary reinstalls. Use `--provider kilo` to restore the
initial default. Codex's `/model` selects a model for the current provider.
The documented slash commands provide no persistent provider switch.
If a managed provider's endpoint changes while custom credential headers are
present, the installer stops so those headers can be reviewed before migration.

| Provider ID | Default model or bridge alias | Codex environment variable |
| --- | --- | --- |
| `kilo` | `nvidia/nemotron-3.5-super-vl:free` | `KILO_KEY` |
| `openrouter` | `nvidia/nemotron-3.5-super-vl:free` | `OPENROUTER_API_KEY` |
| `groq` | `openai/gpt-oss-120b` | `GROQ_API_KEY` |
| `nvidia-nim` | `devskills-nim` | `DEVSKILLS_GATEWAY_KEY` |
| `cloudflare` | `devskills-workers-ai` | `DEVSKILLS_GATEWAY_KEY` |

Provider and model availability change. Free models have quotas or usage
limits. OpenRouter limits free model requests by account and Groq publishes
request and token limits. Workers AI includes 10,000 Neurons per day on
its free allocation. NVIDIA hosted endpoint access depends on the account.
The installer does not send inference requests to validate account access.

- [OpenRouter Responses and quotas](https://openrouter.ai/docs/api/reference/responses/overview) · [OpenRouter FAQ](https://openrouter.ai/docs/faq)
- [Groq Responses and models](https://console.groq.com/docs/responses-api) · [Groq rate limits](https://console.groq.com/docs/rate-limits)
- [Workers AI endpoints](https://developers.cloudflare.com/workers-ai/configuration/open-ai-compatibility/) · [Workers AI pricing](https://developers.cloudflare.com/workers-ai/platform/pricing/)

## Local bridge

NVIDIA NIM and Cloudflare use the example [LiteLLM configuration](../config/litellm.example.yaml).
Codex needs streamed Responses. Cloudflare's direct Responses endpoint is
non-streaming, and the listed NVIDIA endpoint uses Chat Completions.
Copy the example for your own bridge, keep the entries you will use, and
run a LiteLLM proxy on loopback at `127.0.0.1:4000`.

- Set a distinct `DEVSKILLS_GATEWAY_KEY` in Codex's and the bridge's environments.
- For NVIDIA, set `NVIDIA_NIM_API_KEY` in the bridge environment.
- For Cloudflare, set `CLOUDFLARE_API_TOKEN` and
  `CLOUDFLARE_AI_BASE_URL=https://api.cloudflare.com/client/v4/accounts/YOUR_ACCOUNT_ID/ai/v1`.

The upstream API keys are consumed by the bridge. The example does not start
a proxy on the user's behalf. Provider routes and account access must be
checked with the user's own credentials. [LiteLLM Responses bridge](https://docs.litellm.ai/docs/response_api) · [LiteLLM NVIDIA NIM](https://docs.litellm.ai/docs/providers/nvidia_nim)

## Fish credentials

Run `source ./fishEnv.fish` from Fish to enter a key name and a secret.
The value is read silently. Fish universal variables persist on disk and are
exported to child processes. Prefer your usual secret store if on-disk Fish
storage does not suit the machine. Sourcing the script can clear a global
variable that would shadow the saved value in the current Fish session.
