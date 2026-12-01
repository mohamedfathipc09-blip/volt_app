// supabase/functions/generate-ai-response/index.ts
import { serve } from "https://deno.land/std@0.168.0/http/server.ts"

const GROQ_API_KEY = Deno.env.get('GROQ_API_KEY') 
const GROQ_URL = "https://api.groq.com/openai/v1/chat/completions"

// ✅ تمت إضافة Access-Control-Allow-Methods
const corsHeaders = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Headers': 'authorization, x-client-info, apikey, content-type',
  'Access-Control-Allow-Methods': 'POST, GET, OPTIONS', 
}

serve(async (req: Request) => {
  // التعامل مع طلبات OPTIONS (CORS preflight)
  if (req.method === 'OPTIONS') {
    return new Response('ok', { headers: corsHeaders })
  }

  try {
    const { userMessage, history, engineContext } = await req.json()

    let systemPrompt = `أنت Volt AI، مساعد هندسي ذكي ومتعدد المجالات.
تحدث بنفس لغة المستخدم (عربي، إنجليزي، أو لهجة مصرية).
إذا قمت بحسابات كهربائية، اعتمد كلياً على الأرقام التي سأعطيك إياها، واشرح الخطوات والقوانين والوحدات بوضوح.
لا تخترع أرقاماً.`;

    if (engineContext) {
      systemPrompt += `\n\n[نتائج حسابية دقيقة من محرك التطبيق - لا تغيرها]:\n${JSON.stringify(engineContext)}`;
    }

    const messages = [
      { role: "system", content: systemPrompt },
      ...history.map((msg: any) => ({
        role: msg.isUser ? "user" : "assistant",
        content: msg.content
      })),
      { role: "user", content: userMessage }
    ];

    const response = await fetch(GROQ_URL, {
      method: 'POST',
      headers: {
        'Authorization': `Bearer ${GROQ_API_KEY}`,
        'Content-Type': 'application/json',
      },
      body: JSON.stringify({
        model: "qwen/qwen3.8-27b", 
        messages: messages,
        temperature: 0.3,
        max_tokens: 2048,
        stream: false, 
      }),
    })

    if (!response.ok) {
        const errorData = await response.json();
        throw new Error(errorData.error?.message || 'Groq API request failed');
    }

    const data = await response.json()
    const aiText = data.choices[0].message.content

    return new Response(JSON.stringify({ text: aiText }), {
      headers: { ...corsHeaders, 'Content-Type': 'application/json' },
    })

  } catch (error) {
    const errorMessage = error instanceof Error ? error.message : String(error);
    return new Response(JSON.stringify({ error: errorMessage }), {
      status: 500, 
      headers: { ...corsHeaders, 'Content-Type': 'application/json' },
    })
  }
})