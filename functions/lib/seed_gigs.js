"use strict";
Object.defineProperty(exports, "__esModule", { value: true });
exports.SAMPLE_FUNDED_GIGS = void 0;
exports.seedGigsCollection = seedGigsCollection;
const admin = require("firebase-admin");
exports.SAMPLE_FUNDED_GIGS = [
    {
        clientOrgId: 'org_guduvanchery_tech',
        clientOrgName: 'Guduvanchery Tech Labs',
        clientType: 'FinTech Startup · Guduvanchery, Chennai',
        title: 'UPI Intent Deep-Linking & Payment Fallback Flow',
        brief: 'Implement native Android UPI intent handling (PhonePe, Google Pay, Paytm) with seamless automatic fallback to Razorpay Route checkout for failed intent responses.',
        checklist: [
            'Configure Android intent launcher for UPI URI scheme',
            'Handle UPI transaction response parameters (Status, txnId, txnRef)',
            'Add smooth fallback modal for desktop/unsupported devices',
            'Verify 10 test transactions with simulated latency'
        ],
        bountyPaise: 350000, // ₹3,500
        feePaise: 70000, // 20%
        gstPaise: 12600, // 18% of fee
        track: 'Coding and APIs',
        effortHours: 12,
        duration: '5 days',
        state: 'FUNDED',
        countsTowardCertificate: true,
        certificateHours: 12,
    },
    {
        clientOrgId: 'org_omr_cloud',
        clientOrgName: 'OMR Cloud Solutions',
        clientType: 'SaaS Platform · OMR, Chennai',
        title: 'Responsive Feature Comparison & Lead Magnet Page',
        brief: 'Build a lightweight, mobile-responsive pricing and feature matrix screen using Flutter Web/HTML5 with smooth sticky headers and lead capture form.',
        checklist: [
            'Design responsive 3-tier pricing matrix (Starter, Growth, Scale)',
            'Implement sticky comparison table header on mobile scrolling',
            'Form validation with instant phone OTP trigger preview',
            'Sub-second page load performance score on Lighthouse'
        ],
        bountyPaise: 250000, // ₹2,500
        feePaise: 50000,
        gstPaise: 9000,
        track: 'Web and no-code',
        effortHours: 10,
        duration: '4 days',
        state: 'FUNDED',
        countsTowardCertificate: true,
        certificateHours: 10,
    },
    {
        clientOrgId: 'org_guindy_creative',
        clientOrgName: 'Guindy Creative Studios',
        clientType: 'Digital Media Agency · Guindy, Chennai',
        title: 'App Store Screenshot Showcase & 30s Motion Reel',
        brief: 'Design 5 cohesive Google Play Store panoramic promotional screenshots and create an energetic 30-second vertical motion reel highlighting app features.',
        checklist: [
            '5 Play Store screenshots adhering to Google Material 3 guidelines',
            'Render 3D device mockups with Tamil & English copy variants',
            'Produce 1080x1920 60fps promotional motion reel with licensed audio',
            'Export final high-res Figma source files and MP4 exports'
        ],
        bountyPaise: 300000, // ₹3,000
        feePaise: 60000,
        gstPaise: 10800,
        track: 'Design and reels',
        effortHours: 8,
        duration: '3 days',
        state: 'FUNDED',
        countsTowardCertificate: true,
        certificateHours: 8,
    },
    {
        clientOrgId: 'org_tnagar_analytics',
        clientOrgName: 'T. Nagar Retail Analytics',
        clientType: 'Retail Tech · T. Nagar, Chennai',
        title: 'Multi-Store POS Transaction Log Ingestion & Anomalies',
        brief: 'Develop Python/Pandas parser to clean, validate and ingest 50,000 POS daily batch sales records, identifying refund discrepancies and duplicate payments.',
        checklist: [
            'Parse unstructured CSV/JSON POS settlement exports',
            'Detect duplicate transaction IDs and timestamp anomalies',
            'Generate summary JSON report of discrepancies grouped by store',
            'Export cleaned SQLite database with indexed receipt IDs'
        ],
        bountyPaise: 280000, // ₹2,800
        feePaise: 56000,
        gstPaise: 10080,
        track: 'Data',
        effortHours: 10,
        duration: '4 days',
        state: 'FUNDED',
        countsTowardCertificate: true,
        certificateHours: 10,
    },
    {
        clientOrgId: 'org_adyar_tech',
        clientOrgName: 'Adyar Tech Publishing',
        clientType: 'Developer Media · Adyar, Chennai',
        title: 'OpenAPI 3.0 Spec & Postman Collection for Merchant APIs',
        brief: 'Write comprehensive, developer-friendly OpenAPI 3.0 documentation and an executable Postman collection for 14 merchant authentication and checkout endpoints.',
        checklist: [
            'Author OpenAPI 3.0 YAML with schema definitions and response codes',
            'Build Postman collection with dynamic environment variables',
            'Write interactive markdown quickstart guide with curl code snippets',
            'Document rate limiting, error responses, and sandbox test cards'
        ],
        bountyPaise: 200000, // ₹2,000
        feePaise: 40000,
        gstPaise: 7200,
        track: 'Technical content',
        effortHours: 6,
        duration: '3 days',
        state: 'FUNDED',
        countsTowardCertificate: true,
        certificateHours: 6,
    },
    {
        clientOrgId: 'org_sholinganallur_ai',
        clientOrgName: 'Sholinganallur AI Systems',
        clientType: 'Deep Tech Labs · Sholinganallur, Chennai',
        title: 'Customer Churn Prediction Model & Feature Importance',
        brief: 'Build and tune a supervised scikit-learn classifier to predict telecom subscription churn with at least 84% ROC-AUC on real-world Indian demographic data.',
        checklist: [
            'Preprocess mixed categorical features and handle missing data',
            'Train Random Forest & XGBoost classifiers with cross-validation',
            'Evaluate confusion matrix, precision-recall curve, and SHAP feature importance',
            'Package pipeline into a callable inference script with sample input'
        ],
        bountyPaise: 450000, // ₹4,500
        feePaise: 90000,
        gstPaise: 16200,
        track: 'AI and data science',
        effortHours: 15,
        duration: '7 days',
        state: 'FUNDED',
        countsTowardCertificate: true,
        certificateHours: 15,
    },
    {
        clientOrgId: 'org_guindy_iot',
        clientOrgName: 'Guindy Automation Works',
        clientType: 'Industrial IoT · Guindy Industrial Estate, Chennai',
        title: 'MQTT Industrial Sensor Telemetry Ingestion Service',
        brief: 'Implement a resilient MQTT telemetry subscriber in Node.js that ingests machine temperature, vibration, and RPM data and batches entries into Firestore.',
        checklist: [
            'Connect to HiveMQ / Mosquitto broker with TLS authentication',
            'Buffer and batch sensor telemetry packets into 500-record writes',
            'Implement auto-reconnection and offline dead-letter queue',
            'Write healthcheck ping endpoint and memory profile benchmark'
        ],
        bountyPaise: 320000, // ₹3,200
        feePaise: 64000,
        gstPaise: 11520,
        track: 'Coding and APIs',
        effortHours: 10,
        duration: '5 days',
        state: 'FUNDED',
        countsTowardCertificate: true,
        certificateHours: 10,
    },
    {
        clientOrgId: 'org_velachery_commerce',
        clientOrgName: 'Velachery Web Commerce',
        clientType: 'Retail & D2C · Velachery, Chennai',
        title: 'Shopify Realtime Webhook & Inventory Sync Handler',
        brief: 'Build a serverless webhook receiver that captures Shopify order creations, verifies HMAC signatures, and synchronizes real-time warehouse inventory counts.',
        checklist: [
            'Implement HMAC SHA-256 header verification for security',
            'Parse product variant quantity changes and trigger alert thresholds',
            'Idempotency check to prevent duplicate order processing',
            'Deploy test suite simulating 100 concurrent webhook bursts'
        ],
        bountyPaise: 220000, // ₹2,200
        feePaise: 44000,
        gstPaise: 7920,
        track: 'Web and no-code',
        effortHours: 8,
        duration: '4 days',
        state: 'FUNDED',
        countsTowardCertificate: true,
        certificateHours: 8,
    },
    {
        clientOrgId: 'org_annanagar_analytics',
        clientOrgName: 'Anna Nagar Insights',
        clientType: 'EdTech Analytics · Anna Nagar, Chennai',
        title: 'Student Learning Cohort Aggregation Pipeline',
        brief: 'Create SQL and Python rollup pipelines that aggregate student quiz performance, average completion times, and topic mastery into daily analytics tables.',
        checklist: [
            'Write optimized SQL aggregation queries for student cohort data',
            'Compute daily rolling 7-day retention and completion rates',
            'Export formatted Excel/CSV executive summary with data visualizations',
            'Set up automated validation script to flag missing student records'
        ],
        bountyPaise: 300000, // ₹3,000
        feePaise: 60000,
        gstPaise: 10800,
        track: 'Data',
        effortHours: 10,
        duration: '5 days',
        state: 'FUNDED',
        countsTowardCertificate: true,
        certificateHours: 10,
    },
    {
        clientOrgId: 'org_omr_motion',
        clientOrgName: 'OMR Motion & Reels',
        clientType: 'Creative Production · OMR Tech Corridor, Chennai',
        title: '30s High-Energy Instagram Product Feature Reel',
        brief: 'Produce a vibrant 30-second vertical 9:16 Instagram reel highlighting TaskPulse escrow security and UPI payment ease for college students.',
        checklist: [
            'Write dynamic script with relatable college student pain points',
            'Create 2D motion graphics illustrating instant escrow guarantee',
            'Sound design with upbeat royalty-free audio and Tamil voiceover overlay',
            'Deliver final 1080x1920 MP4 video and editable project files'
        ],
        bountyPaise: 250000, // ₹2,500
        feePaise: 50000,
        gstPaise: 9000,
        track: 'Design and reels',
        effortHours: 8,
        duration: '3 days',
        state: 'FUNDED',
        countsTowardCertificate: true,
        certificateHours: 8,
    }
];
async function seedGigsCollection() {
    const db = admin.firestore();
    const batch = db.batch();
    const gigIds = [];
    for (let i = 0; i < exports.SAMPLE_FUNDED_GIGS.length; i++) {
        const gigData = exports.SAMPLE_FUNDED_GIGS[i];
        const gigRef = db.collection('gigs').doc(`sample_funded_gig_${i + 1}`);
        gigIds.push(gigRef.id);
        batch.set(gigRef, {
            ...gigData,
            createdAt: admin.firestore.FieldValue.serverTimestamp(),
            updatedAt: admin.firestore.FieldValue.serverTimestamp()
        }, { merge: true });
    }
    await batch.commit();
    return { count: gigIds.length, gigIds };
}
//# sourceMappingURL=seed_gigs.js.map