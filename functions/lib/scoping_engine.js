"use strict";
Object.defineProperty(exports, "__esModule", { value: true });
exports.runAiScoping = runAiScoping;
const generative_ai_1 = require("@google/generative-ai");
function getGeminiClient() {
    const apiKey = process.env.GEMINI_API_KEY;
    if (!apiKey) {
        throw new Error('GEMINI_API_KEY environment variable is required');
    }
    return new generative_ai_1.GoogleGenerativeAI(apiKey);
}
const FALLBACK_TEMPLATES = {
    'coding': {
        title: 'REST API & Webhook Integration Module',
        template: 'API Integration Template',
        brief: 'Implement authenticated API endpoint consumption with automated retry logic, error handling, and unit test harness.',
        deliverables: [
            'Configured HTTP client service with exponential backoff',
            'Data mapping and JSON schema serialization',
            'Integration unit test suite with 80%+ coverage',
            'README guide with curl test payloads'
        ],
        checklist: [
            'All unit tests pass without network dependency',
            'Handles HTTP 429 rate limit with retry-after header',
            'Code adheres to lint and type checking standard'
        ],
        effortHours: 10,
        duration: '5 days',
        suggestedBountyPaise: 300000 // ₹3,000
    },
    'web': {
        title: 'Mobile-Responsive Feature Comparison & Lead Magnet',
        template: 'Responsive Web Landing Page',
        brief: 'Build a high-converting, mobile-first responsive landing section with interactive comparison toggle and validated lead form.',
        deliverables: [
            'Mobile-responsive layout in modern Flutter/HTML5',
            'Interactive tiered comparison table with smooth touch scrolling',
            'Input form with real-time phone/email regex validation',
            'Fast performance with sub-second asset load'
        ],
        checklist: [
            'Zero layout shift or overflow on 360px to 1440px viewports',
            'Form inputs validate inline and show clear error states',
            'Valid HTML5 semantic structure and accessibility markup'
        ],
        effortHours: 8,
        duration: '4 days',
        suggestedBountyPaise: 250000 // ₹2,500
    },
    'design': {
        title: 'Product Launch 30s Motion Reel & App Store Graphics',
        template: 'Motion Design & Store Assets',
        brief: 'Create an eye-catching 30-second vertical social reel and 5 cohesive mobile screenshot mockups highlighting core features.',
        deliverables: [
            '5 Play Store panoramic mockups with localized typography',
            '30-second 1080x1920 60fps vertical reel with sound sync',
            'Editable Figma design file with organized typography styles',
            'Compressed MP4 and high-res PNG export package'
        ],
        checklist: [
            'Matches Material Design 3 and Android guideline specs',
            'Reel renders cleanly at 60fps with clear audio normalization',
            'Figma frames cleanly named and grouped with auto-layout'
        ],
        effortHours: 8,
        duration: '3 days',
        suggestedBountyPaise: 280000 // ₹2,800
    },
    'data': {
        title: 'ETL Log Ingestion & Settlement Anomaly Detection',
        template: 'Data Pipeline & Analysis',
        brief: 'Develop clean Python/SQL ingestion script to parse transactional records, detect discrepancies, and compute daily summary metrics.',
        deliverables: [
            'Automated batch parser for CSV and nested JSON payloads',
            'Data anomaly detection script flagging duplicates and refunds',
            'Clean SQLite database schema with indexed transaction IDs',
            'Summary executive metrics report with key aggregations'
        ],
        checklist: [
            'Processes 10k rows in under 10 seconds without memory leaks',
            'Accurately catches 100% of injected test anomalies',
            'Code adheres to PEP 8 standards with descriptive docstrings'
        ],
        effortHours: 10,
        duration: '4 days',
        suggestedBountyPaise: 320000 // ₹3,200
    },
    'content': {
        title: 'OpenAPI 3.0 Documentation & Postman API Collection',
        template: 'Technical API Documentation',
        brief: 'Author developer-friendly, interactive documentation and a runnable Postman test collection for developer APIs.',
        deliverables: [
            'OpenAPI 3.0 specification in valid YAML format',
            'Interactive Postman environment collection with pre-request scripts',
            'Markdown quickstart tutorial with copy-pasteable curl examples',
            'Error code glossary and sandbox testing credential guide'
        ],
        checklist: [
            'OpenAPI specification passes Spectral lint validation',
            'All endpoints executable with mocked 200/400/401 responses',
            'Clear step-by-step onboarding flow for new developers'
        ],
        effortHours: 6,
        duration: '3 days',
        suggestedBountyPaise: 200000 // ₹2,000
    },
    'ai': {
        title: 'Supervised Classifier Model & Evaluation Pipeline',
        template: 'Machine Learning Classification',
        brief: 'Train and validate an ML classifier on tabular customer data, report feature importance, and package an inference function.',
        deliverables: [
            'Data preprocessing script handling imbalanced target labels',
            'Trained Random Forest/XGBoost classifier with cross-validation',
            'Model evaluation report with confusion matrix and ROC-AUC curve',
            'Inference wrapper function accepting single JSON records'
        ],
        checklist: [
            'Achieves >= 82% ROC-AUC on holdout test partition',
            'Inference pipeline executes in < 50ms per record',
            'Saved model artifact in standard joblib/pickle format'
        ],
        effortHours: 12,
        duration: '6 days',
        suggestedBountyPaise: 420000 // ₹4,200
    }
};
async function runAiScoping(brief, category) {
    const catKey = (category || 'coding').toLowerCase();
    const normalizedKey = Object.keys(FALLBACK_TEMPLATES).find(k => catKey.includes(k)) || 'coding';
    const fallback = FALLBACK_TEMPLATES[normalizedKey];
    if (!brief || brief.trim().length < 5) {
        return fallback;
    }
    const prompt = `
You are the AI Scoping Assistant for TaskPulse by QuantNexs Technologies.
TaskPulse provides paid micro-internships for engineering students (3-7 days, 5-15 hours, ₹1,500 - ₹5,000 bounty).

A company has provided the following project brief:
Category: "${category}"
Brief: "${brief}"

Generate a structured micro-internship plan.
Return ONLY a valid JSON object with EXACTLY this structure:
{
  "title": "Concise, professional project title (5-9 words)",
  "template": "Appropriate template name",
  "brief": "Refined and expanded project description (2-3 sentences)",
  "deliverables": [
    "Deliverable 1 with specific output",
    "Deliverable 2 with specific output",
    "Deliverable 3 with specific output"
  ],
  "checklist": [
    "Machine-checkable test criteria 1",
    "Machine-checkable test criteria 2",
    "Machine-checkable test criteria 3"
  ],
  "effortHours": (number between 6 and 15),
  "duration": "Duration (e.g. '4 days', '5 days', or '7 days')",
  "suggestedBountyPaise": (integer paise between 150000 and 450000)
}
No markdown formatting, no code fences, just the raw JSON string.
`;
    try {
        const model = getGeminiClient().getGenerativeModel({ model: 'gemini-2.5-flash' });
        const response = await model.generateContent(prompt);
        const text = response.response.text().trim();
        const cleanJson = text.replace(/^```json\s*/i, '').replace(/^```\s*/i, '').replace(/\s*```$/, '').trim();
        const parsed = JSON.parse(cleanJson);
        return {
            title: parsed.title || fallback.title,
            template: parsed.template || fallback.template,
            brief: parsed.brief || fallback.brief,
            deliverables: Array.isArray(parsed.deliverables) && parsed.deliverables.length > 0 ? parsed.deliverables : fallback.deliverables,
            checklist: Array.isArray(parsed.checklist) && parsed.checklist.length > 0 ? parsed.checklist : fallback.checklist,
            effortHours: typeof parsed.effortHours === 'number' && parsed.effortHours >= 5 ? parsed.effortHours : fallback.effortHours,
            duration: parsed.duration || fallback.duration,
            suggestedBountyPaise: typeof parsed.suggestedBountyPaise === 'number' && parsed.suggestedBountyPaise >= 150000 ? parsed.suggestedBountyPaise : fallback.suggestedBountyPaise
        };
    }
    catch (err) {
        console.warn('AI scoping error or fallback:', err);
        return {
            ...fallback,
            brief: `${brief.trim()} — ${fallback.brief}`
        };
    }
}
//# sourceMappingURL=scoping_engine.js.map