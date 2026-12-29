import { execFile } from "node:child_process"
import { promisify } from "node:util"
import { Plugin, Provider } from "@opencode/plugin"

const run = promisify(execFile)

// https://vercel.com/docs/ai-gateway/token-pass/models-and-routing
// Fast variants and dated snapshots are not featured. A Token Pass key rejects them.
const FEATURED = [
  "moonshotai/kimi-k3",
  "moonshotai/kimi-k3.1-pro",
  "zai/glm-5.3",
  "zai/glm-5.3-flash",
  "deepseek/deepseek-v4.1-flash",
]

const providerID = Provider.ID.make("token-pass")

const KEYCHAIN_SERVICE = "Vercel AI Gateway"
const KEYCHAIN_ACCOUNT = "vercel-ai-gateway"

async function lookup(command: string, args: string[]) {
  const { stdout } = await run(command, args).catch(() => ({ stdout: "" }))
  return stdout.trim()
}

// Token source, first match wins:
//   1. TOKEN_PASS_API_KEY, for any machine or CI
//   2. macOS Keychain (`security add-generic-password -s "Vercel AI Gateway" -a vercel-ai-gateway -w`)
//   3. Linux Secret Service, i.e. gnome-keyring on Omarchy:
//      secret-tool store --label="Vercel AI Gateway" service "Vercel AI Gateway" account vercel-ai-gateway
async function readApiKey() {
  const fromEnv = process.env.TOKEN_PASS_API_KEY?.trim()
  if (fromEnv) return fromEnv

  if (process.platform === "darwin") {
    return lookup("/usr/bin/security", [
      "find-generic-password",
      "-s",
      KEYCHAIN_SERVICE,
      "-a",
      KEYCHAIN_ACCOUNT,
      "-w",
    ])
  }

  return lookup("secret-tool", [
    "lookup",
    "service",
    KEYCHAIN_SERVICE,
    "account",
    KEYCHAIN_ACCOUNT,
  ])
}

export default Plugin.define({
  id: "schniz.vercel-token-pass",
  async setup(ctx) {
    const apiKey = await readApiKey()
    if (!apiKey) {
      throw new Error(
        "NO API KEY. Set TOKEN_PASS_API_KEY or store it in the system keychain (see vercel-token-pass.ts).",
      )
    }

    await ctx.provider.transform((editor) => {
      const source = editor.get("vercel")
      const models = FEATURED.flatMap((id) => {
        const model = source?.models.get(id)
        if (!model) return []
        const copy = structuredClone(model)
        delete copy.canonical
        copy.providerID = providerID
        copy.variants = copy.variants.filter((variant) => variant.id !== "fast")
        if (copy.settings) delete copy.settings.apiKey
        return [copy]
      })

      editor.add({
        info: {
          ...Provider.Info.empty(providerID),
          name: "Token Pass",
          activation: "enabled",
          package: "@opencode/ai/providers/vercel-ai-gateway",
          settings: {
            apiKey,
            baseURL: "https://ai-gateway.vercel.sh/v1",
          },
          body: {
            providerOptions: {
              gateway: { only: ["token-pass"] },
            },
          },
        },
        models,
      })
    })
  },
})
