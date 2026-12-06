"use strict";
Object.defineProperty(exports, "__esModule", { value: true });
exports.INTERVIEW_QUESTIONS = exports.APTITUDE_BANK = exports.TASK_PROMPTS = void 0;
exports.TASK_PROMPTS = {
    coding: {
        track: 'coding',
        prompt: 'Write a TypeScript or Dart function that implements an in-memory rate limiter with a sliding window of 60 seconds allowing at most N requests per IP. Explain your concurrency strategy and data structure choice.',
        rubric: 'Score based on correctness (sliding window logic, timestamps), data structure efficiency (queue/deque or sorted set), edge case handling (clock drift, memory cleanup), and code clarity.',
        promptVersion: 'v1.0'
    },
    web: {
        track: 'web',
        prompt: 'Design a responsive pricing card layout component for a SaaS product with Monthly/Annual toggles. Detail the CSS Flexbox/Grid structure, accessibility (ARIA labels, keyboard navigation), and mobile layout adaptation.',
        rubric: 'Score based on accessibility best practices (ARIA, tab focus), responsive CSS breakdown (breakpoints, flex/grid), clean semantic HTML, and handling toggle state transitions.',
        promptVersion: 'v1.0'
    },
    design: {
        track: 'design',
        prompt: 'You are tasked with redesigning the mobile checkout flow for an Indian e-commerce app to improve conversion. Specify the 3 key UI friction points you would address, your color/typography hierarchy choices, and your proposed micro-interactions.',
        rubric: 'Score based on understanding of Indian payment UX (UPI priority, OTP autofill), typographic scale and contrast, visual hierarchy, and thoughtful micro-interaction design.',
        promptVersion: 'v1.0'
    },
    data: {
        track: 'data',
        prompt: 'Given a table `gig_transactions (transaction_id, gig_id, student_id, amount_paise, status, created_at)`, write an optimized SQL query to find the monthly total payout and rolling 3-month average for each student over the last year.',
        rubric: 'Score based on SQL query correctness (window functions like AVG() OVER, DATE_TRUNC), handling integer paise conversion, date filtering, and query performance considerations.',
        promptVersion: 'v1.0'
    },
    content: {
        track: 'content',
        prompt: 'Draft an API quickstart guide (200-300 words) for a developer integrating TaskPulse Webhooks to receive real-time payment status updates. Include payload sample, signature verification header, and retry handling advice.',
        rubric: 'Score based on technical accuracy (HMAC verification, idempotent webhook processing), clear developer tone, concise formatting (code snippets, headers), and error handling guidance.',
        promptVersion: 'v1.0'
    },
    ai: {
        track: 'ai',
        prompt: 'You need to evaluate the accuracy of a RAG pipeline answering customer support questions from internal documentation. Propose an evaluation framework, including 3 quantitative metrics, dataset generation strategy, and synthetic test creation.',
        rubric: 'Score based on depth of RAG metrics (faithfulness, answer relevance, context recall), dataset diversity, automated LLM-as-judge setup, and handling hallucination edge cases.',
        promptVersion: 'v1.0'
    }
};
exports.APTITUDE_BANK = [
    // 1. Coding and APIs (6 questions)
    {
        id: 'code_1',
        track: 'coding',
        question: 'What is the time complexity of looking up a key in a well-distributed Hash Table?',
        options: ['O(1) average, O(n) worst-case', 'O(log n) average and worst-case', 'O(n) average, O(1) worst-case', 'O(1) strictly under all conditions'],
        correctIndex: 0,
        explanation: 'Hash table lookups are O(1) on average, but degrade to O(n) in worst-case collisions.'
    },
    {
        id: 'code_2',
        track: 'coding',
        question: 'Which HTTP status code is most appropriate when a requested resource is created successfully via POST?',
        options: ['200 OK', '201 Created', '202 Accepted', '204 No Content'],
        correctIndex: 1,
        explanation: 'HTTP 201 Created indicates the request succeeded and led to resource creation.'
    },
    {
        id: 'code_3',
        track: 'coding',
        question: 'In Dart and Flutter, what is the primary benefit of using "const" constructors for widgets?',
        options: ['Permits dynamic state modification at runtime', 'Enables widget reuse across frames without re-instantiation', 'Forces asynchronous rendering on background threads', 'Bypasses the Flutter element tree entirely'],
        correctIndex: 1,
        explanation: 'const canonicalizes the instance so Flutter does not rebuild or reallocate it when ancestors update.'
    },
    {
        id: 'code_4',
        track: 'coding',
        question: 'What does "idempotency" mean in the context of RESTful APIs?',
        options: ['Multiple identical requests have the exact same server state effect as a single request', 'The API returns responses in less than 50ms', 'The endpoint requires cryptographic authentication tokens', 'The request can only be executed once ever in the database'],
        correctIndex: 0,
        explanation: 'An idempotent operation produces the same server state regardless of how many times it is repeated.'
    },
    {
        id: 'code_5',
        track: 'coding',
        question: 'Which concurrency issue occurs when two threads simultaneously modify shared memory without locks?',
        options: ['Deadlock', 'Race condition', 'Starvation', 'Buffer overflow'],
        correctIndex: 1,
        explanation: 'A race condition occurs when outcome depends on the nondeterministic execution order of threads.'
    },
    {
        id: 'code_6',
        track: 'coding',
        question: 'In Git, what does the command `git cherry-pick <commit>` do?',
        options: ['Deletes the specified commit from history', 'Applies the changes from a specific commit onto the current HEAD', 'Reverts all commits up to the specified hash', 'Squashes all commits in the branch into one'],
        correctIndex: 1,
        explanation: 'git cherry-pick takes the diff from an existing commit and commits it onto the current branch.'
    },
    // 2. Web and no-code (6 questions)
    {
        id: 'web_1',
        track: 'web',
        question: 'What does CSS `box-sizing: border-box` do?',
        options: ['Adds a default 1px black border to all elements', 'Includes padding and border in the element\'s total width and height calculation', 'Excludes margins from the page layout', 'Restricts the element from overflowing outside its container'],
        correctIndex: 1,
        explanation: 'border-box makes width and height include content, padding, and borders.'
    },
    {
        id: 'web_2',
        track: 'web',
        question: 'Which HTML attribute should always be provided on `<img>` tags for accessibility and SEO?',
        options: ['title', 'alt', 'caption', 'name'],
        correctIndex: 1,
        explanation: 'The alt attribute provides alternative text for screen readers and search engines.'
    },
    {
        id: 'web_3',
        track: 'web',
        question: 'What is the primary difference between CSS `display: flex` and `display: grid`?',
        options: ['Flexbox is primarily 1-dimensional (row or column), while Grid is 2-dimensional (rows and columns)', 'Grid only works on mobile devices while Flexbox is for desktop', 'Flexbox cannot center child items vertically', 'Grid does not support gap properties'],
        correctIndex: 0,
        explanation: 'Flexbox arranges along a single axis; CSS Grid arranges items across two dimensions.'
    },
    {
        id: 'web_4',
        track: 'web',
        question: 'In Webflow or modern frontend, what does "CMS collection" refer to?',
        options: ['A database schema that generates dynamic page templates and repeatable items', 'A folder containing static JavaScript files', 'A server cache mechanism for CSS stylesheets', 'A paid template marketplace asset'],
        correctIndex: 0,
        explanation: 'CMS collections store structured database items that populate dynamic layout pages.'
    },
    {
        id: 'web_5',
        track: 'web',
        question: 'Which of the following creates an asynchronous non-blocking script load in HTML?',
        options: ['<script defer>', '<script block>', '<script inline>', '<script sync>'],
        correctIndex: 0,
        explanation: 'defer downloads the script in parallel and executes it only after the HTML document is parsed.'
    },
    {
        id: 'web_6',
        track: 'web',
        question: 'What is the recommended minimum contrast ratio for normal body text under WCAG AA standards?',
        options: ['2:1', '3:1', '4.5:1', '7:1'],
        correctIndex: 2,
        explanation: 'WCAG AA requires at least 4.5:1 for normal body text and 3:1 for large text.'
    },
    // 3. Design and reels (6 questions)
    {
        id: 'design_1',
        track: 'design',
        question: 'In UI design, what is an "affordance"?',
        options: ['The monetary cost of building a feature', 'Visual clues in an object that indicate how it can be used or interacted with', 'The font size ratio between headings and body', 'The color gradient angle of a button'],
        correctIndex: 1,
        explanation: 'Affordance is a property of an interface that signals its operational capability (e.g. elevated button implies clickability).'
    },
    {
        id: 'design_2',
        track: 'design',
        question: 'What is the 60-30-10 rule in color theory for digital interfaces?',
        options: ['60% dominant base color, 30% secondary/supporting tone, 10% accent/call-to-action color', '60% saturation, 30% brightness, 10% alpha opacity', '60% text, 30% imagery, 10% whitespace', '60 seconds video, 30 seconds audio, 10 seconds title'],
        correctIndex: 0,
        explanation: 'The 60-30-10 rule balances dominant neutral (60%), secondary structural (30%), and accent focal points (10%).'
    },
    {
        id: 'design_3',
        track: 'design',
        question: 'In video reels editing, what is the purpose of a "hook" in the first 3 seconds?',
        options: ['To display the company copyright statement', 'To capture viewer attention and prevent scrolling before drop-off occurs', 'To test audio playback volume levels', 'To compress the video file format for faster streaming'],
        correctIndex: 1,
        explanation: 'The hook grips user curiosity or emotional relevance to minimize immediate drop-off.'
    },
    {
        id: 'design_4',
        track: 'design',
        question: 'In Figma, what feature allows components to automatically adjust spacing and padding as child content changes?',
        options: ['Smart Animate', 'Auto Layout', 'Masking', 'Boolean Groups'],
        correctIndex: 1,
        explanation: 'Auto Layout dynamically refits padding, alignment, and distribution as contents change.'
    },
    {
        id: 'design_5',
        track: 'design',
        question: 'What does "kerning" refer to in typography?',
        options: ['The vertical distance between two lines of text', 'The proportional adjustment of spacing between two individual characters', 'The boldness weight of a font typeface', 'The angle of italicized characters'],
        correctIndex: 1,
        explanation: 'Kerning adjusts the space between two specific adjacent letterforms.'
    },
    {
        id: 'design_6',
        track: 'design',
        question: 'Which aspect ratio is standard for vertical social reels and TikTok/Shorts?',
        options: ['16:9', '4:3', '1:1', '9:16'],
        correctIndex: 3,
        explanation: '9:16 (1080x1920) is the standard vertical fullscreen video ratio.'
    },
    // 4. Data (6 questions)
    {
        id: 'data_1',
        track: 'data',
        question: 'What is the key difference between `WHERE` and `HAVING` in an SQL query?',
        options: ['WHERE filters rows before aggregation; HAVING filters groups after aggregation', 'WHERE only works on strings; HAVING works on numeric fields', 'HAVING cannot be used with GROUP BY clauses', 'There is no difference; they are aliases'],
        correctIndex: 0,
        explanation: 'WHERE filters individual records prior to grouping; HAVING filters aggregated groupings.'
    },
    {
        id: 'data_2',
        track: 'data',
        question: 'What does the median represent in a dataset?',
        options: ['The arithmetic average of all numbers', 'The value that separates the higher half from the lower half of sorted data', 'The most frequently occurring value in the set', 'The difference between maximum and minimum values'],
        correctIndex: 1,
        explanation: 'The median is the 50th percentile value in a sorted distribution.'
    },
    {
        id: 'data_3',
        track: 'data',
        question: 'In relational databases, what guarantees ACID compliance?',
        options: ['Asynchronous, Cached, Indexed, Distributed', 'Atomicity, Consistency, Isolation, Durability', 'Active, Concurrent, Integrated, Dynamic', 'Automated, Clustered, Isolated, Dedicated'],
        correctIndex: 1,
        explanation: 'ACID guarantees reliable transaction processing across database engines.'
    },
    {
        id: 'data_4',
        track: 'data',
        question: 'Which Python library is standard for high-performance tabular data manipulation and analysis?',
        options: ['matplotlib', 'pandas', 'requests', 'pytest'],
        correctIndex: 1,
        explanation: 'pandas is the industry standard for dataframe manipulation in Python.'
    },
    {
        id: 'data_5',
        track: 'data',
        question: 'What type of join returns all rows from the left table, and matched rows from the right table?',
        options: ['INNER JOIN', 'LEFT OUTER JOIN', 'RIGHT OUTER JOIN', 'CROSS JOIN'],
        correctIndex: 1,
        explanation: 'LEFT OUTER JOIN preserves every row from the left table, filling nulls where no right match exists.'
    },
    {
        id: 'data_6',
        track: 'data',
        question: 'What is data normalization primarily designed to reduce in database design?',
        options: ['Data redundancy and undesirable update anomalies', 'Query latency on multi-million row scans', 'Storage hardware cost only', 'Network bandwidth usage'],
        correctIndex: 0,
        explanation: 'Normalization organizes data to avoid duplicate values and prevent update/deletion anomalies.'
    },
    // 5. Technical content (6 questions)
    {
        id: 'content_1',
        track: 'content',
        question: 'What is the primary objective of a "Getting Started" guide in software documentation?',
        options: ['To catalog every API parameter and internal error code', 'To guide a newcomer from zero to their first successful "Hello World" or API call quickly', 'To explain the historical evolution of the programming language', 'To advertise enterprise pricing tiers'],
        correctIndex: 1,
        explanation: 'A quickstart maximizes time-to-first-value with a clear, minimal working tutorial.'
    },
    {
        id: 'content_2',
        track: 'content',
        question: 'What does the Diátaxis documentation framework classify content into?',
        options: ['Tutorials, How-To Guides, Reference, and Explanation', 'Frontend, Backend, Database, and DevOps', 'Free, Pro, Enterprise, and Custom', 'Draft, In-Review, Approved, and Published'],
        correctIndex: 0,
        explanation: 'Diátaxis separates docs into Tutorials (learning), How-To (practical tasks), Reference (lookup), and Explanation (conceptual).'
    },
    {
        id: 'content_3',
        track: 'content',
        question: 'In API documentation, why should sample JSON responses always accompany endpoint specifications?',
        options: ['Because browsers cannot read HTTP status codes', 'To give developers an immediate visual contract of payload shapes and key naming conventions', 'To satisfy search engine crawler requirements only', 'To prevent API rate limit penalties'],
        correctIndex: 1,
        explanation: 'Concrete payload examples show exact types, nestings, and naming conventions.'
    },
    {
        id: 'content_4',
        track: 'content',
        question: 'What is the passive voice trap that technical writers often advise avoiding?',
        options: ['Writing code snippets in Python instead of C', 'Sentences where the actor is hidden (e.g. "The file was deleted" vs "The server deletes the file")', 'Writing documentation in markdown rather than PDF', 'Using active verbs in numbered steps'],
        correctIndex: 1,
        explanation: 'Active voice clarifies who or what performs the action, making instructions direct.'
    },
    {
        id: 'content_5',
        track: 'content',
        question: 'What is Semantic Versioning (SemVer) format `MAJOR.MINOR.PATCH` convention?',
        options: ['MAJOR=breaking changes, MINOR=backwards-compatible features, PATCH=bug fixes', 'MAJOR=yearly release, MINOR=monthly update, PATCH=daily build', 'MAJOR=UI redesign, MINOR=database changes, PATCH=typos', 'MAJOR=client requests, MINOR=internal code, PATCH=security alerts'],
        correctIndex: 0,
        explanation: 'SemVer increments MAJOR for breaking API changes, MINOR for backwards-compatible features, PATCH for fixes.'
    },
    {
        id: 'content_6',
        track: 'content',
        question: 'Why should error messages in documentation include both "Cause" and "Resolution"?',
        options: ['To increase page word count for SEO', 'To enable developers to diagnose the exact mistake and implement the direct fix immediately', 'Because HTTP servers cannot return error messages automatically', 'To fulfill GDPR compliance regulations'],
        correctIndex: 1,
        explanation: 'Developers encountering errors need to understand why it failed and the exact step to recover.'
    },
    // 6. AI and data science (6 questions)
    {
        id: 'ai_1',
        track: 'ai',
        question: 'In LLMs, what is "hallucination"?',
        options: ['When a model processes visual image files instead of text', 'When a model generates factually incorrect or ungrounded statements with high grammatical confidence', 'When the GPU runs out of VRAM memory', 'When the token context length is exceeded'],
        correctIndex: 1,
        explanation: 'Hallucination is the generation of non-factual or fabricated information.'
    },
    {
        id: 'ai_2',
        track: 'ai',
        question: 'What is the purpose of RAG (Retrieval-Augmented Generation)?',
        options: ['To compress large neural networks onto microcontrollers', 'To ground LLM outputs by dynamically retrieving relevant facts from an external knowledge base into the prompt context', 'To retrain model weights on every user query in real time', 'To replace tokenizers with recurrent memory'],
        correctIndex: 1,
        explanation: 'RAG retrieves relevant external documents and attaches them to the prompt to supply accurate context.'
    },
    {
        id: 'ai_3',
        track: 'ai',
        question: 'What does "temperature" control in an LLM text generation request?',
        options: ['The CPU chip temperature on the inference server', 'The randomness and sampling diversity of next-token predictions', 'The maximum number of tokens returned in the response', 'The speed of network packet transmission'],
        correctIndex: 1,
        explanation: 'Lower temperature yields deterministic/focused text; higher temperature produces diverse/creative tokens.'
    },
    {
        id: 'ai_4',
        track: 'ai',
        question: 'In vector search and semantic retrieval, what mathematical metric is commonly used to measure distance between normalized embedding vectors?',
        options: ['Cosine similarity', 'Levenshtein edit distance', 'Hamming distance', 'R-squared coefficient'],
        correctIndex: 0,
        explanation: 'Cosine similarity measures the angle between vectors, capturing semantic closeness.'
    },
    {
        id: 'ai_5',
        track: 'ai',
        question: 'What is "Few-Shot Prompting"?',
        options: ['Prompting the model without any examples', 'Providing a few demonstration input-output pairs inside the prompt to guide target behavior', 'Running fine-tuning over 3 epochs', 'Retrying a failed API call up to 3 times'],
        correctIndex: 1,
        explanation: 'Few-shot prompting shows the model examples of desired inputs and outputs directly in context.'
    },
    {
        id: 'ai_6',
        track: 'ai',
        question: 'Which metric measures the proportion of retrieved documents that were actually relevant?',
        options: ['Recall', 'Precision', 'F1 Score', 'Perplexity'],
        correctIndex: 1,
        explanation: 'Precision is true positives divided by total retrieved results (quality of retrieval).'
    }
];
exports.INTERVIEW_QUESTIONS = {
    coding: [
        'Describe a challenging bug you encountered in a recent project. How did you diagnose and resolve it?',
        'How do you approach writing clean, maintainable code when faced with tight project deadlines?',
        'How do you test and verify your API endpoints before deploying or opening a PR?'
    ],
    web: [
        'Walk us through how you ensure a webpage looks great and performs smoothly on mobile screens.',
        'Describe a time you had to optimize page load performance or asset delivery.',
        'How do you communicate with designers when translating a Figma mock into production code?'
    ],
    design: [
        'How do you balance aesthetic creativity with functional usability in user interfaces?',
        'Tell us about a design critique that changed your approach to a product flow.',
        'What tools and techniques do you use to test whether users find a layout intuitive?'
    ],
    data: [
        'How do you approach cleaning and validating untidy or incomplete real-world datasets?',
        'Explain how you would communicate complex data insights to a non-technical stakeholder.',
        'Describe an interesting trend or pattern you discovered in a dataset and what action it informed.'
    ],
    content: [
        'How do you approach understanding a complex technical topic before writing documentation for it?',
        'How do you balance deep technical precision with accessibility for beginner developers?',
        'Tell us about feedback you received on your technical writing and how you incorporated it.'
    ],
    ai: [
        'How do you measure whether a prompt or RAG pipeline is providing reliable, accurate answers?',
        'Describe how you stay up-to-date with rapid developments in AI and machine learning.',
        'How do you approach designing guardrails to prevent harmful or inappropriate model outputs?'
    ]
};
//# sourceMappingURL=skilltrace_seed.js.map