const admin = require("firebase-admin");
const serviceAccount = require("./serviceAccountKey.json");

admin.initializeApp({
    credential: admin.credential.cert(serviceAccount)
});

const db = admin.firestore();

const COMMON_TOYS = [
    {
        name: "Lego / Building Blocks",
        category: "Construction",
        growthBoost: { "creativity": 8, "logic": 7, "physical": 4, "focus": 6 },
        associatedInterests: ["Construction", "Puzzle"]
    },
    {
        name: "Origami Paper",
        category: "Arts & Crafts",
        growthBoost: { "creativity": 6, "logic": 5, "physical": 7, "focus": 8 },
        associatedInterests: ["Arts & Crafts", "Nature"]
    },
    {
        name: "Play-Doh",
        category: "Arts & Crafts",
        growthBoost: { "creativity": 9, "physical": 6, "social": 4 },
        associatedInterests: ["Arts & Crafts", "Pretend Play"]
    },
    {
        name: "Standard Puzzle (50-100 pcs)",
        category: "Puzzle",
        growthBoost: { "logic": 8, "focus": 9, "physical": 3 },
        associatedInterests: ["Puzzle", "Nature"]
    },
    {
        name: "Toy Kitchen Set",
        category: "Pretend Play",
        growthBoost: { "social": 9, "language": 8, "creativity": 7 },
        associatedInterests: ["Pretend Play", "Social"]
    },
    {
        name: "Board Game (Simple)",
        category: "Social",
        growthBoost: { "social": 10, "logic": 6, "language": 7, "focus": 5 },
        associatedInterests: ["Puzzle", "Social"]
    }
];

async function seedToys() {
    const collectionRef = db.collection("master_toys");

    for (const toy of COMMON_TOYS) {
        // Check if exists to avoid duplicates
        const snapshot = await collectionRef.where("name", "==", toy.name).get();
        if (snapshot.empty) {
            await collectionRef.add(toy);
            console.log(`Added: ${toy.name}`);
        } else {
            console.log(`Skipped: ${toy.name} (Already exists)`);
        }
    }
    console.log("Seeding complete.");
}

seedToys().catch(console.error);
