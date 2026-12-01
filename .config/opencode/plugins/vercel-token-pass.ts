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

async function readApiKeyFromKeychain() {
  const { stdout } = await run("/usr/bin/security", [
    "find-generic-password",
    "-s",
    "Vercel AI Gateway",
    "-a",
    "vercel-ai-gateway",
    "-w",
  ]).catch(() => ({ stdout: "" }))
  return stdout.trim()
}

export default Plugin.define({
  id: "schniz.vercel-token-pass",
  async setup(ctx) {
    const apiKey = await readApiKeyFromKeychain();
    if (!apiKey) {
      throw new Error("NO API KEY.")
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
