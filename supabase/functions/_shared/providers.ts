// Modular AI Provider Interface for Taskora Edge Functions.
// Supports Google Gemini (Free Tier), Groq (Free Tier + Whisper), OpenRouter (:free),
// Mistral (Free Mode), Anthropic Claude (BYOK), OpenAI (BYOK), DeepSeek (BYOK), and Custom OpenAI-compatible.

export interface AIRequest {
  providerId: string;
  modelSlug: string;
  apiKey: string;
  baseUrl?: string | null;
  systemPrompt: string;
  userPrompt: string;
  messages?: Array<{ role: 'user' | 'assistant'; content: string }>;
  jsonMode?: boolean;
  temperature?: number;
}

export interface AIResponse {
  text: string;
  promptTokens: number;
  completionTokens: number;
  totalTokens: number;
  latencyMs: number;
  providerUsed: string;
  modelUsed: string;
}

export interface AIProviderAdapter {
  id: string;
  complete(req: AIRequest): Promise<AIResponse>;
}

async function callOpenAICompatible(endpoint: string, req: AIRequest, extraHeaders: Record<string, string> = {}): Promise<AIResponse> {
  const start = Date.now();
  const messages = [
    { role: 'system', content: req.systemPrompt },
    ...(req.messages ?? []),
    { role: 'user', content: req.userPrompt },
  ];

  const payload: Record<string, unknown> = {
    model: req.modelSlug,
    messages,
    temperature: req.temperature ?? 0.3,
  };
  if (req.jsonMode) {
    payload.response_format = { type: 'json_object' };
  }

  const res = await fetch(`${endpoint.replace(/\/$/, '')}/chat/completions`, {
    method: 'POST',
    headers: {
      'Content-Type': 'application/json',
      Authorization: `Bearer ${req.apiKey}`,
      ...extraHeaders,
    },
    body: JSON.stringify(payload),
  });

  if (!res.ok) {
    const errText = await res.text();
    throw new Error(`Provider ${req.providerId} (${res.status}): ${errText.slice(0, 300)}`);
  }

  const data = await res.json();
  const text = data.choices?.[0]?.message?.content ?? '';
  const usage = data.usage ?? {};
  return {
    text,
    promptTokens: usage.prompt_tokens ?? 0,
    completionTokens: usage.completion_tokens ?? 0,
    totalTokens: usage.total_tokens ?? 0,
    latencyMs: Date.now() - start,
    providerUsed: req.providerId,
    modelUsed: data.model ?? req.modelSlug,
  };
}

const geminiAdapter: AIProviderAdapter = {
  id: 'gemini',
  async complete(req: AIRequest): Promise<AIResponse> {
    const start = Date.now();
    const model = req.modelSlug || 'gemini-2.5-flash';
    const contents = [
      ...(req.messages ?? []).map((m) => ({
        role: m.role === 'assistant' ? 'model' : 'user',
        parts: [{ text: m.content }],
      })),
      { role: 'user', parts: [{ text: req.userPrompt }] },
    ];
    const body: Record<string, unknown> = {
      systemInstruction: { parts: [{ text: req.systemPrompt }] },
      contents,
      generationConfig: {
        temperature: req.temperature ?? 0.3,
        ...(req.jsonMode ? { responseMimeType: 'application/json' } : {}),
      },
    };
    const url = `https://generativelanguage.googleapis.com/v1beta/models/${encodeURIComponent(model)}:generateContent?key=${encodeURIComponent(req.apiKey)}`;
    const res = await fetch(url, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify(body),
    });
    if (!res.ok) {
      const errText = await res.text();
      throw new Error(`Gemini (${res.status}): ${errText.slice(0, 300)}`);
    }
    const data = await res.json();
    const text = data.candidates?.[0]?.content?.parts?.map((p: { text?: string }) => p.text ?? '').join('') ?? '';
    const meta = data.usageMetadata ?? {};
    return {
      text,
      promptTokens: meta.promptTokenCount ?? 0,
      completionTokens: meta.candidatesTokenCount ?? 0,
      totalTokens: meta.totalTokenCount ?? 0,
      latencyMs: Date.now() - start,
      providerUsed: 'gemini',
      modelUsed: model,
    };
  },
};

const anthropicAdapter: AIProviderAdapter = {
  id: 'anthropic',
  async complete(req: AIRequest): Promise<AIResponse> {
    const start = Date.now();
    const model = req.modelSlug || 'claude-sonnet-4-20250514';
    const messages = [
      ...(req.messages ?? []),
      { role: 'user', content: req.userPrompt },
    ];
    const res = await fetch('https://api.anthropic.com/v1/messages', {
      method: 'POST',
      headers: {
        'Content-Type': 'application/json',
        'x-api-key': req.apiKey,
        'anthropic-version': '2023-06-01',
      },
      body: JSON.stringify({
        model,
        max_tokens: 2048,
        system: req.systemPrompt,
        messages,
      }),
    });
    if (!res.ok) {
      const errText = await res.text();
      throw new Error(`Anthropic (${res.status}): ${errText.slice(0, 300)}`);
    }
    const data = await res.json();
    const text = data.content?.map((c: { text?: string }) => c.text ?? '').join('') ?? '';
    const usage = data.usage ?? {};
    return {
      text,
      promptTokens: usage.input_tokens ?? 0,
      completionTokens: usage.output_tokens ?? 0,
      totalTokens: (usage.input_tokens ?? 0) + (usage.output_tokens ?? 0),
      latencyMs: Date.now() - start,
      providerUsed: 'anthropic',
      modelUsed: model,
    };
  },
};

const adapters: Record<string, AIProviderAdapter> = {
  gemini: geminiAdapter,
  anthropic: anthropicAdapter,
  groq: {
    id: 'groq',
    complete: (req) => callOpenAICompatible('https://api.groq.com/openai/v1', req),
  },
  openrouter: {
    id: 'openrouter',
    complete: (req) =>
      callOpenAICompatible('https://openrouter.ai/api/v1', req, {
        'HTTP-Referer': Deno.env.get('VITE_APP_URL') ?? 'https://taskora.app',
        'X-Title': 'Taskora',
      }),
  },
  mistral: {
    id: 'mistral',
    complete: (req) => callOpenAICompatible('https://api.mistral.ai/v1', req),
  },
  openai: {
    id: 'openai',
    complete: (req) => callOpenAICompatible('https://api.openai.com/v1', req),
  },
  deepseek: {
    id: 'deepseek',
    complete: (req) => callOpenAICompatible('https://api.deepseek.com/v1', req),
  },
  custom: {
    id: 'custom',
    complete: (req) => {
      if (!req.baseUrl) throw new Error('Custom provider requires a baseUrl');
      return callOpenAICompatible(req.baseUrl, req);
    },
  },
};

export function getProviderAdapter(providerId: string): AIProviderAdapter {
  const adapter = adapters[providerId];
  if (!adapter) throw new Error(`Unsupported AI provider: ${providerId}`);
  return adapter;
}

export function getServerDefaultKey(providerId: string): string | undefined {
  const map: Record<string, string | undefined> = {
    gemini: Deno.env.get('GEMINI_API_KEY'),
    groq: Deno.env.get('GROQ_API_KEY'),
    openrouter: Deno.env.get('OPENROUTER_API_KEY'),
    mistral: Deno.env.get('MISTRAL_API_KEY'),
  };
  return map[providerId];
}
