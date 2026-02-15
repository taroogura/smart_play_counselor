const { onCall } = require("firebase-functions/v2/https");
const { initializeApp } = require("firebase-admin/app");
const { getFirestore } = require("firebase-admin/firestore");
const { VertexAI } = require("@google-cloud/vertexai");

initializeApp();
const db = getFirestore();

// Initialize Vertex AI
// Ensure GCLOUD_PROJECT env var is set or hardcode your project ID for testing
const project = process.env.GCLOUD_PROJECT || "smart-play-counselor";
const location = "us-central1";
const vertexAI = new VertexAI({ project: project, location: location });

// Model references
const generativeModel = vertexAI.getGenerativeModel({ model: "gemini-1.5-pro" });
// Vision capabilities included in newer models, but separating logic for clarity
const visionModel = vertexAI.getGenerativeModel({ model: "gemini-1.5-pro" });

/**
 * Suggest Play Plan
 * Generates a specific play activity based on context.
 */
exports.suggestPlayPlan = onCall(async (request) => {
    // Authentication check
    if (!request.auth) {
        throw new functions.https.HttpsError(
            "unauthenticated",
            "The function must be called while authenticated."
        );
    }

    const { childId, durationMinutes } = request.data;
    const uid = request.auth.uid;

    try {
        // 1. Fetch Data
        const childDoc = await db.collection("users").doc(uid).collection("children").doc(childId).get();
        if (!childDoc.exists) {
            throw new functions.https.HttpsError("not-found", "Child profile not found.");
        }
        const childData = childDoc.data();

        // Fetch Toys
        const toysSnapshot = await db.collection("users").doc(uid).collection("toys").get();
        // Simplified: Just use names for now
        const toysList = toysSnapshot.docs.map(doc => doc.data().name);
        const toysString = toysList.length > 0 ? toysList.join(", ") : "Household items (paper, boxes, etc.)";

        // Calculate Age
        const birthDate = childData.birthDate.toDate();
        const ageYears = _calculateAge(birthDate);

        // 2. Construct Prompt
        const prompt = `
      You are a professional Child Development Expert and creative play counselor.
      
      Task: Suggest ONE specific, creative indoor play activity.
      
      Context:
      - Child Age: ${ageYears} years old
      - Gender: ${childData.gender}
      - Interests (0-10 scale): ${JSON.stringify(childData.interestMetrics)}
      - Developmental Areas to Improve (0-10 scale, lower is better to target): ${JSON.stringify(childData.growthMetrics)}
      - Available Toys/Resources: ${toysString}
      - Target Duration: ${durationMinutes} minutes

      Format Requirement:
      Respond ONLY with valid JSON. Do not include markdown code blocks. Structure:
      {
        "title": "Creative Activity Name",
        "intro": "Brief hook to get the child excited",
        "instructions": ["Step 1", "Step 2", "Step 3"],
        "reasoning": "Explanation of how this helps their specific growth areas",
        "materialsNeeded": ["Item 1", "Item 2"]
      }
    `;

        // 3. Call Vertex AI
        const result = await generativeModel.generateContent(prompt);
        const response = await result.response;
        const text = response.candidates[0].content.parts[0].text;

        // Clean potential markdown code blocks
        const jsonStr = text.replace(/```json/g, "").replace(/```/g, "").trim();

        return JSON.parse(jsonStr);

    } catch (error) {
        console.error("Error generating play plan:", error);
        throw new functions.https.HttpsError("internal", "Failed to generate suggestion.", error);
    }
});

/**
 * Analyze Toy Image
 * Identifies a toy from an image and suggests growth/interest metrics.
 * Note: Actual image bytes/url handling depends on client upload strategy.
 * Here we assume client sends a GCS GS URI or Base64 (Vertex supports both).
 */
exports.analyzeToyImage = onCall(async (request) => {
    if (!request.auth) {
        throw new functions.https.HttpsError("unauthenticated", "User must be logged in.");
    }

    const { imageUri, mimeType } = request.data;
    // imageUri expected to be 'gs://bucket/path/to/image'

    try {
        const prompt = `
      Identify this toy. 
      Return a JSON object with:
      - "name": General name of the toy
      - "category": Best fit category (Construction, Pretend Play, Arts, Puzzle, Music, Nature)
      - "growthBoost": Object with scores 1-5 for: creativity, logic, physical, language, social, focus
      - "associatedInterests": Array of strings (related interests)
    `;

        const filePart = {
            fileData: {
                fileUri: imageUri,
                mimeType: mimeType || "image/jpeg",
            },
        };

        const textPart = {
            text: prompt,
        };

        const result = await visionModel.generateContent({
            contents: [{ role: "user", parts: [filePart, textPart] }],
        });

        const response = await result.response;
        const text = response.candidates[0].content.parts[0].text;
        const jsonStr = text.replace(/```json/g, "").replace(/```/g, "").trim();

        return JSON.parse(jsonStr);

    } catch (error) {
        console.error("Error analyzing toy:", error);
        throw new functions.https.HttpsError("internal", "Failed to analyze image.", error);
    }
});

function _calculateAge(birthDate) {
    const diff = Date.now() - birthDate.getTime();
    const ageDate = new Date(diff);
    return Math.abs(ageDate.getUTCFullYear() - 1970);
}
