import { NextResponse, type NextRequest } from "next/server";
import { getGroqApiKey } from "@/server/env";

export const runtime = "nodejs";

const MAX_AUDIO_BYTES = 2 * 1024 * 1024; // 2MB limit

export async function POST(req: NextRequest) {
  try {
    // 1. Authenticate via X-App-Key header
    const appKeyHeader =
      req.headers.get("x-app-key") || req.headers.get("X-App-Key");
    const configuredAppKey =
      process.env.APP_KEY || process.env.LEDGER_APP_KEY;

    if (!appKeyHeader || !appKeyHeader.trim()) {
      return NextResponse.json(
        { error: "Unauthorized: Missing X-App-Key header" },
        { status: 401 }
      );
    }

    if (configuredAppKey && appKeyHeader !== configuredAppKey) {
      return NextResponse.json(
        { error: "Unauthorized: Invalid X-App-Key header" },
        { status: 401 }
      );
    }

    // 2. Enforce 2MB body limit on Content-Length header if present
    const contentLength = req.headers.get("content-length");
    if (contentLength && parseInt(contentLength, 10) > MAX_AUDIO_BYTES) {
      return NextResponse.json(
        { error: "Audio payload exceeds the 2MB limit" },
        { status: 413 }
      );
    }

    // 3. Parse multipart form data
    const formData = await req.formData();
    const audioBlob = formData.get("file") ?? formData.get("audio");

    if (!audioBlob || !(audioBlob instanceof Blob)) {
      return NextResponse.json(
        { error: "Audio file is required (pass in 'file' or 'audio' field)." },
        { status: 400 }
      );
    }

    // Enforce 2MB size limit on actual blob
    if (audioBlob.size > MAX_AUDIO_BYTES) {
      return NextResponse.json(
        { error: "Audio payload exceeds the 2MB limit" },
        { status: 413 }
      );
    }

    if (audioBlob.size === 0) {
      return NextResponse.json(
        { error: "Audio payload is empty." },
        { status: 400 }
      );
    }

    // 4. API Key
    const apiKey = getGroqApiKey() || process.env.GROQ_API_KEY;
    if (!apiKey) {
      return NextResponse.json(
        { error: "GROQ_API_KEY is not configured on the server." },
        { status: 500 }
      );
    }

    // Optional prompt and language
    const promptParam = formData.get("prompt");
    const prompt =
      typeof promptParam === "string" && promptParam.trim()
        ? promptParam.trim()
        : undefined;

    const languageParam = formData.get("language");
    const language =
      typeof languageParam === "string" && languageParam.trim()
        ? languageParam.trim()
        : undefined;

    // 5. Forward to Groq Whisper API
    const upstreamFormData = new FormData();
    const fileName =
      audioBlob instanceof File && audioBlob.name
        ? audioBlob.name
        : "audio.m4a";

    upstreamFormData.append("file", audioBlob, fileName);
    upstreamFormData.append("model", "whisper-large-v3-turbo");
    upstreamFormData.append("response_format", "json");
    upstreamFormData.append("temperature", "0.2");

    if (prompt) {
      upstreamFormData.append("prompt", prompt);
    }
    if (language) {
      upstreamFormData.append("language", language);
    }

    const upstreamResponse = await fetch(
      "https://api.groq.com/openai/v1/audio/transcriptions",
      {
        method: "POST",
        headers: {
          Authorization: `Bearer ${apiKey}`,
        },
        body: upstreamFormData,
      }
    );

    if (!upstreamResponse.ok) {
      const errorText = await upstreamResponse.text();
      let errorMessage = `Groq API error (${upstreamResponse.status})`;
      try {
        const errorJson = JSON.parse(errorText);
        if (errorJson?.error?.message) {
          errorMessage = errorJson.error.message;
        }
      } catch {
        if (errorText) errorMessage = errorText;
      }
      return NextResponse.json(
        { error: errorMessage },
        {
          status:
            upstreamResponse.status >= 500 ? 502 : upstreamResponse.status,
        }
      );
    }

    const data = await upstreamResponse.json();
    return NextResponse.json({ text: data.text || "" });
  } catch (err: unknown) {
    const message =
      err instanceof Error ? err.message : "Internal server error";
    return NextResponse.json({ error: message }, { status: 500 });
  }
}
