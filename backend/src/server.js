import 'dotenv/config';

import cors from 'cors';
import express from 'express';
import { applicationDefault, initializeApp } from 'firebase-admin/app';
import { getAuth } from 'firebase-admin/auth';

const port = Number(process.env.PORT ?? 3000);
const projectId = process.env.FIREBASE_PROJECT_ID;
const geminiApiKey = process.env.GEMINI_API_KEY;
const geminiModel = process.env.GEMINI_MODEL ?? 'gemini-3.5-flash-lite';
const maxBodyBytes = '16kb';
const requestWindowMs = 60_000;
const maxRequestsPerWindow = 5;
const requestCounts = new Map();

if (!projectId) {
  throw new Error('FIREBASE_PROJECT_ID is required. See backend/.env.example.');
}

initializeApp({
  credential: applicationDefault(),
  projectId,
});

const app = express();
const configuredOrigins = (process.env.ALLOWED_ORIGINS ?? '')
  .split(',')
  .map((origin) => origin.trim())
  .filter(Boolean);

app.disable('x-powered-by');
app.use(
  cors({
    origin(origin, callback) {
      // Native clients do not send Origin. With no configured allowlist, CORS
      // remains open for local development; Firebase auth is still required.
      if (!origin || configuredOrigins.length === 0 || configuredOrigins.includes(origin)) {
        callback(null, true);
      } else {
        callback(new Error('Origin is not allowed by CORS.'));
      }
    },
    methods: ['GET', 'POST', 'OPTIONS'],
    allowedHeaders: ['Authorization', 'Content-Type'],
  }),
);
app.use(express.json({ limit: maxBodyBytes }));

app.get('/health', (_request, response) => {
  response.json({ status: 'ok' });
});

app.use('/api', async (request, response, next) => {
  const authorization = request.headers.authorization ?? '';
  const match = /^Bearer\s+(.+)$/i.exec(authorization);
  if (!match) {
    return response.status(401).json({
      error: { code: 'unauthenticated', message: 'Đăng nhập để sử dụng gợi ý công thức.' },
    });
  }

  try {
    const decodedToken = await getAuth().verifyIdToken(match[1]);
    request.user = { uid: decodedToken.uid };
    next();
  } catch {
    response.status(401).json({
      error: { code: 'unauthenticated', message: 'Phiên đăng nhập đã hết hạn. Hãy đăng nhập lại.' },
    });
  }
});

app.post('/api/recipes', async (request, response) => {
  const { ingredients, servings, languageCode } = request.body ?? {};
  const validationError = validateRecipeRequest(ingredients, servings, languageCode);
  if (validationError) {
    return response.status(400).json({
      error: { code: 'invalid-argument', message: validationError },
    });
  }

  const rateLimit = checkRateLimit(request.user.uid);
  if (!rateLimit.allowed) {
    response.set('Retry-After', String(rateLimit.retryAfterSeconds));
    return response.status(429).json({
      error: {
        code: 'rate-limited',
        message: 'Bạn tạo gợi ý quá nhanh. Vui lòng đợi một phút rồi thử lại.',
        quotaExhausted: false,
      },
    });
  }

  if (!geminiApiKey) {
    return response.status(503).json({
      error: {
        code: 'service-unavailable',
        message: 'Backend chưa được cấu hình Gemini API key.',
      },
    });
  }

  try {
    const result = await requestGemini({ ingredients, servings, languageCode });
    response.json({ recipes: result });
  } catch (error) {
    const statusCode = Number(error.statusCode) || 502;
    console.error('Recipe generation failed:', {
      statusCode,
      code: error.code ?? 'upstream-error',
      reason: error.name ?? 'Error',
    });
    response.status(statusCode).json({
      error: {
        code: error.code ?? 'upstream-error',
        message: error.publicMessage ?? 'Không thể tạo gợi ý công thức lúc này. Vui lòng thử lại sau.',
        quotaExhausted: error.quotaExhausted ?? false,
      },
    });
  }
});

app.use((error, _request, response, _next) => {
  if (error?.type === 'entity.too.large') {
    return response.status(413).json({
      error: { code: 'payload-too-large', message: 'Dữ liệu gửi lên quá lớn.' },
    });
  }
  if (error?.message === 'Origin is not allowed by CORS.') {
    return response.status(403).json({
      error: { code: 'origin-not-allowed', message: 'Nguồn truy cập này không được phép.' },
    });
  }
  console.error('Unhandled request error:', error);
  response.status(500).json({
    error: { code: 'internal', message: 'Backend gặp lỗi. Vui lòng thử lại sau.' },
  });
});

app.listen(port, () => {
  console.log(`OptiMeal backend listening on port ${port}`);
});

function validateRecipeRequest(ingredients, servings, languageCode) {
  if (!Array.isArray(ingredients) || ingredients.length < 1 || ingredients.length > 30) {
    return 'Hãy gửi từ 1 đến 30 nguyên liệu.';
  }
  if (ingredients.some((item) => typeof item !== 'string' || item.trim().length === 0 || item.length > 200)) {
    return 'Mỗi nguyên liệu phải có nội dung và không dài quá 200 ký tự.';
  }
  if (!Number.isInteger(servings) || servings < 1 || servings > 20) {
    return 'Số người ăn phải nằm trong khoảng từ 1 đến 20.';
  }
  if (!['vi', 'en'].includes(languageCode)) {
    return 'Ngôn ngữ chỉ hỗ trợ vi hoặc en.';
  }
  return null;
}

function checkRateLimit(uid) {
  const now = Date.now();
  const current = requestCounts.get(uid);
  if (!current || now >= current.resetAt) {
    requestCounts.set(uid, { count: 1, resetAt: now + requestWindowMs });
    return { allowed: true, retryAfterSeconds: 0 };
  }
  if (current.count >= maxRequestsPerWindow) {
    return {
      allowed: false,
      retryAfterSeconds: Math.max(1, Math.ceil((current.resetAt - now) / 1000)),
    };
  }
  current.count += 1;
  return { allowed: true, retryAfterSeconds: 0 };
}

async function requestGemini({ ingredients, servings, languageCode }) {
  const responseLanguage = languageCode === 'en' ? 'English' : 'Vietnamese';
  const prompt = `
Bạn là trợ lý gợi ý món ăn tại Việt Nam. Hãy tạo đúng 3 công thức thực tế,
an toàn và phù hợp cho ${servings} người ăn, ưu tiên dùng thực phẩm sau.
Danh sách có thể gồm nguyên liệu tươi hoặc món ăn đã nấu chín người dùng nhận được;
nếu là món chín, hãy gợi ý cách kết hợp hoặc biến tấu phù hợp:
${ingredients.map((item) => `- ${item.trim()}`).join('\n')}

Trả lời hoàn toàn bằng ${responseLanguage}. Các nguyên liệu/định lượng nên phù hợp khẩu phần.
Không tự khẳng định thực phẩm còn an toàn nếu người dùng không cung cấp hạn dùng.
`;

  let upstreamResponse;
  try {
    upstreamResponse = await fetch('https://generativelanguage.googleapis.com/v1beta/interactions', {
      method: 'POST',
      headers: {
        'Content-Type': 'application/json',
        'x-goog-api-key': geminiApiKey,
      },
      body: JSON.stringify({
        model: geminiModel,
        input: prompt,
        generation_config: { max_output_tokens: 4096 },
        response_format: {
          type: 'text',
          mime_type: 'application/json',
          schema: recipeResponseSchema,
        },
      }),
      signal: AbortSignal.timeout(90_000),
    });
  } catch (error) {
    const timeout = error?.name === 'TimeoutError' || error?.name === 'AbortError';
    console.error('Gemini request did not complete:', {
      reason: error?.name ?? 'Error',
      timeout,
    });
    throw Object.assign(new Error('Gemini request failed.'), {
      statusCode: 502,
      publicMessage: timeout
        ? 'Gemini phản hồi quá lâu. Vui lòng thử lại.'
        : 'Không thể kết nối tới Gemini. Hãy thử lại sau.',
    });
  }

  const payload = await upstreamResponse.json().catch(() => ({}));
  if (!upstreamResponse.ok) {
    const upstreamError = payload?.error ?? {};
    console.error('Gemini returned an error:', {
      statusCode: upstreamResponse.status,
      code: upstreamError.status ?? upstreamError.code ?? 'unknown',
    });
    const lowerMessage = String(upstreamError.message ?? '').toLowerCase();
    const quotaExhausted = upstreamError.status === 'RESOURCE_EXHAUSTED' ||
      lowerMessage.includes('quota') ||
      lowerMessage.includes('daily limit');
    const rateLimited = upstreamResponse.status === 429 && !quotaExhausted;
    throw Object.assign(new Error('Gemini rejected the request.'), {
      statusCode: quotaExhausted || rateLimited ? 429 : 502,
      code: quotaExhausted
        ? 'quota-exhausted'
        : rateLimited
          ? 'rate-limited'
          : 'upstream-error',
      quotaExhausted,
      publicMessage: quotaExhausted
        ? 'Hạn mức Gemini đã hết. Hãy thử lại sau khi quota được cấp lại.'
        : rateLimited
          ? 'Gemini đang xử lý quá nhiều yêu cầu. Hãy đợi một chút rồi thử lại.'
          : 'Gemini không xử lý được yêu cầu. Vui lòng thử lại sau.',
    });
  }

  const outputText = (payload.steps ?? [])
    .filter((step) => step.type === 'model_output')
    .flatMap((step) => step.content ?? [])
    .filter((part) => part.type === 'text')
    .map((part) => part.text ?? '')
    .join('');
  if (!outputText) {
    throw Object.assign(new Error('Gemini returned an empty response.'), {
      statusCode: 502,
      publicMessage: 'Gemini không trả về công thức. Vui lòng thử lại.',
    });
  }

  try {
    const parsed = JSON.parse(outputText);
    if (!Array.isArray(parsed.recipes) || parsed.recipes.length === 0) {
      throw new Error('Missing recipes array.');
    }
    return parsed.recipes;
  } catch {
    throw Object.assign(new Error('Gemini returned invalid recipe JSON.'), {
      statusCode: 502,
      publicMessage: 'Gemini trả về dữ liệu không hợp lệ. Vui lòng thử lại.',
    });
  }
}

const recipeResponseSchema = {
  type: 'object',
  properties: {
    recipes: {
      type: 'array',
      items: {
        type: 'object',
        properties: {
          title: { type: 'string' },
          description: { type: 'string' },
          prepMinutes: { type: 'integer' },
          cookMinutes: { type: 'integer' },
          ingredients: { type: 'array', items: { type: 'string' } },
          steps: { type: 'array', items: { type: 'string' } },
          safetyNotes: { type: 'array', items: { type: 'string' } },
        },
        required: [
          'title',
          'description',
          'prepMinutes',
          'cookMinutes',
          'ingredients',
          'steps',
          'safetyNotes',
        ],
      },
    },
  },
  required: ['recipes'],
};
