import { describe, it, expect, vi, beforeEach, afterEach } from "vitest";
import { POST } from "@/app/api/v1/voice/transcribe/route";
import { NextRequest } from "next/server";

describe("POST /api/v1/voice/transcribe", () => {
  const originalEnv = process.env;

  beforeEach(() => {
    process.env = { ...originalEnv };
    vi.restoreAllMocks();
  });

  afterEach(() => {
    process.env = originalEnv;
  });

  it("returns 401 when X-App-Key header is missing", async () => {
    const formData = new FormData();
    formData.append("file", new Blob(["fake audio"], { type: "audio/m4a" }));

    const req = new NextRequest("http://localhost:3000/api/v1/voice/transcribe", {
      method: "POST",
      body: formData,
    });

    const res = await POST(req);
    expect(res.status).toBe(401);
    const json = await res.json();
    expect(json.error).toContain("Missing X-App-Key");
  });

  it("returns 401 when X-App-Key does not match configured APP_KEY", async () => {
    process.env.APP_KEY = "expected-secret-key";

    const formData = new FormData();
    formData.append("file", new Blob(["fake audio"], { type: "audio/m4a" }));

    const req = new NextRequest("http://localhost:3000/api/v1/voice/transcribe", {
      method: "POST",
      headers: {
        "x-app-key": "wrong-key",
      },
      body: formData,
    });

    const res = await POST(req);
    expect(res.status).toBe(401);
    const json = await res.json();
    expect(json.error).toContain("Invalid X-App-Key");
  });

  it("returns 413 when payload exceeds 2MB limit", async () => {
    process.env.APP_KEY = "test-key";

    // 2MB + 10 bytes
    const oversizedBlob = new Blob([new Uint8Array(2 * 1024 * 1024 + 10)], {
      type: "audio/m4a",
    });
    const formData = new FormData();
    formData.append("file", oversizedBlob);

    const req = new NextRequest("http://localhost:3000/api/v1/voice/transcribe", {
      method: "POST",
      headers: {
        "x-app-key": "test-key",
      },
      body: formData,
    });

    const res = await POST(req);
    expect(res.status).toBe(413);
    const json = await res.json();
    expect(json.error).toContain("2MB limit");
  });

  it("returns 400 when audio file is missing", async () => {
    process.env.APP_KEY = "test-key";

    const formData = new FormData();
    formData.append("prompt", "Ramesh 500");

    const req = new NextRequest("http://localhost:3000/api/v1/voice/transcribe", {
      method: "POST",
      headers: {
        "x-app-key": "test-key",
      },
      body: formData,
    });

    const res = await POST(req);
    expect(res.status).toBe(400);
    const json = await res.json();
    expect(json.error).toContain("Audio file is required");
  });

  it("returns 400 when audio payload is empty", async () => {
    process.env.APP_KEY = "test-key";

    const formData = new FormData();
    formData.append("file", new Blob([], { type: "audio/m4a" }));

    const req = new NextRequest("http://localhost:3000/api/v1/voice/transcribe", {
      method: "POST",
      headers: {
        "x-app-key": "test-key",
      },
      body: formData,
    });

    const res = await POST(req);
    expect(res.status).toBe(400);
    const json = await res.json();
    expect(json.error).toContain("empty");
  });

  it("successfully forwards audio to Groq Whisper and returns transcript", async () => {
    process.env.APP_KEY = "test-key";
    process.env.GROQ_API_KEY = "gsk_mock_test_key";

    const mockFetch = vi.fn().mockResolvedValue({
      ok: true,
      status: 200,
      json: async () => ({ text: "Ramesh 2 chai 40 rupaye baaki" }),
    });
    global.fetch = mockFetch;

    const audioBlob = new Blob([new Uint8Array(5000)], { type: "audio/m4a" });
    const formData = new FormData();
    formData.append("file", audioBlob, "voice.m4a");
    formData.append("prompt", "Ramesh, Suresh, Vikram");
    formData.append("language", "hi");

    const req = new NextRequest("http://localhost:3000/api/v1/voice/transcribe", {
      method: "POST",
      headers: {
        "x-app-key": "test-key",
      },
      body: formData,
    });

    const res = await POST(req);
    expect(res.status).toBe(200);
    const json = await res.json();
    expect(json.text).toBe("Ramesh 2 chai 40 rupaye baaki");

    expect(mockFetch).toHaveBeenCalledTimes(1);
    const [fetchUrl, fetchOptions] = mockFetch.mock.calls[0];
    expect(fetchUrl).toBe("https://api.groq.com/openai/v1/audio/transcriptions");
    expect(fetchOptions.method).toBe("POST");
    expect(fetchOptions.headers.Authorization).toBe("Bearer gsk_mock_test_key");
  });

  it("handles upstream Groq error gracefully", async () => {
    process.env.APP_KEY = "test-key";
    process.env.GROQ_API_KEY = "gsk_mock_test_key";

    global.fetch = vi.fn().mockResolvedValue({
      ok: false,
      status: 429,
      text: async () => JSON.stringify({ error: { message: "Rate limit reached" } }),
    });

    const audioBlob = new Blob([new Uint8Array(5000)], { type: "audio/m4a" });
    const formData = new FormData();
    formData.append("file", audioBlob);

    const req = new NextRequest("http://localhost:3000/api/v1/voice/transcribe", {
      method: "POST",
      headers: {
        "x-app-key": "test-key",
      },
      body: formData,
    });

    const res = await POST(req);
    expect(res.status).toBe(429);
    const json = await res.json();
    expect(json.error).toBe("Rate limit reached");
  });
});
