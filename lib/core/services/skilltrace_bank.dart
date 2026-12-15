class SkillTraceQuestion {
  final String id;
  final String question;
  final List<String> options;

  const SkillTraceQuestion({
    required this.id,
    required this.question,
    required this.options,
  });
}

class SkillTraceBank {
  static const Map<String, List<SkillTraceQuestion>> questions = {
    'Coding and APIs': [
      SkillTraceQuestion(
        id: 'code_1',
        question: 'What is the time complexity of looking up a key in a well-distributed Hash Table?',
        options: ['O(1) average, O(n) worst-case', 'O(log n) average and worst-case', 'O(n) average, O(1) worst-case', 'O(1) strictly under all conditions'],
      ),
      SkillTraceQuestion(
        id: 'code_2',
        question: 'Which HTTP status code is most appropriate when a requested resource is created successfully via POST?',
        options: ['200 OK', '201 Created', '202 Accepted', '204 No Content'],
      ),
      SkillTraceQuestion(
        id: 'code_3',
        question: 'In Dart and Flutter, what is the primary benefit of using "const" constructors for widgets?',
        options: ['Permits dynamic state modification at runtime', 'Enables widget reuse across frames without re-instantiation', 'Forces asynchronous rendering on background threads', 'Bypasses the Flutter element tree entirely'],
      ),
      SkillTraceQuestion(
        id: 'code_4',
        question: 'Which HTTP method is idempotent and typically used to replace an entire existing resource?',
        options: ['POST', 'PUT', 'PATCH', 'CONNECT'],
      ),
      SkillTraceQuestion(
        id: 'code_5',
        question: 'Why are idempotency keys used in payment and webhook APIs?',
        options: ['To compress JSON bodies', 'To safely retry requests without executing duplicate charges or mutations', 'To bypass TLS verification', 'To rotate JWT secrets automatically'],
      ),
      SkillTraceQuestion(
        id: 'code_6',
        question: 'What does HTTP status code 429 indicate?',
        options: ['Unauthorized access', 'Too Many Requests (rate limit exceeded)', 'Resource permanently moved', 'Gateway timeout'],
      ),
      SkillTraceQuestion(
        id: 'code_7',
        question: 'In Flutter, which widget prevents child layouts from overlapping system status or navigation bars?',
        options: ['Stack', 'SafeArea', 'SizedBox', 'Opacity'],
      ),
      SkillTraceQuestion(
        id: 'code_8',
        question: 'What is the worst-case time complexity of Binary Search on a sorted array of size n?',
        options: ['O(1)', 'O(log n)', 'O(n)', 'O(n log n)'],
      ),
      SkillTraceQuestion(
        id: 'code_9',
        question: 'Which data structure follows LIFO (Last-In, First-Out) order?',
        options: ['Queue', 'Stack', 'Heap', 'HashMap'],
      ),
      SkillTraceQuestion(
        id: 'code_10',
        question: 'In REST APIs, where should Bearer authentication tokens normally be sent?',
        options: ['URL query parameter', 'Authorization HTTP header', 'Cookie path only', 'JSON response body'],
      ),
      SkillTraceQuestion(
        id: 'code_11',
        question: 'What is the purpose of an index on a database column?',
        options: ['Encrypt rows at rest', 'Speed up lookup and range queries at the cost of extra write overhead', 'Prevent null values automatically', 'Remove duplicate tables'],
      ),
      SkillTraceQuestion(
        id: 'code_12',
        question: 'In Dart async programming, what does "await" do inside an async function?',
        options: ['Blocks the entire OS thread', 'Suspends execution of the function until the Future completes', 'Spawns a new isolate automatically', 'Cancels pending streams'],
      ),
      SkillTraceQuestion(
        id: 'code_13',
        question: 'Which Git command creates and switches to a new branch in one step (modern syntax)?',
        options: ['git merge -b feat', 'git switch -c feat', 'git pull origin feat', 'git reset --hard feat'],
      ),
      SkillTraceQuestion(
        id: 'code_14',
        question: 'Why should monetary amounts in fintech databases be stored as integer paise/cents rather than floats?',
        options: ['Integers take more memory', 'Floating-point arithmetic introduces rounding errors', 'JSON does not support decimals', 'SQL cannot sum floats'],
      ),
      SkillTraceQuestion(
        id: 'code_15',
        question: 'What does CORS protect against in web browsers?',
        options: ['SQL injection', 'Unauthorized cross-origin requests from malicious sites to your API', 'Buffer overflows in C++', 'DNS cache poisoning'],
      ),
    ],
    'Web and no-code': [
      SkillTraceQuestion(
        id: 'web_1',
        question: 'What does CSS box-sizing: border-box do?',
        options: ['Adds a default 1px black border to all elements', 'Includes padding and border in the element total width and height calculation', 'Excludes margins from the page layout', 'Restricts the element from overflowing outside its container'],
      ),
      SkillTraceQuestion(
        id: 'web_2',
        question: 'Which HTML attribute should always be provided on <img> tags for accessibility and SEO?',
        options: ['title', 'alt', 'caption', 'name'],
      ),
      SkillTraceQuestion(
        id: 'web_3',
        question: 'What is the primary difference between CSS display: flex and display: grid?',
        options: ['Flexbox is primarily 1-dimensional (row or column), while Grid is 2-dimensional (rows and columns)', 'Grid only works on mobile devices while Flexbox is for desktop', 'Flexbox cannot center child items vertically', 'Grid does not support gap properties'],
      ),
      SkillTraceQuestion(
        id: 'web_4',
        question: 'Which Core Web Vital measures visual stability and unexpected layout shifts?',
        options: ['LCP (Largest Contentful Paint)', 'CLS (Cumulative Layout Shift)', 'TTFB (Time to First Byte)', 'FCP (First Contentful Paint)'],
      ),
      SkillTraceQuestion(
        id: 'web_5',
        question: 'Which CSS unit scales relative to the root <html> font size?',
        options: ['px', 'rem', 'vh', 'cm'],
      ),
      SkillTraceQuestion(
        id: 'web_6',
        question: 'Why is semantic HTML (<header>, <main>, <nav>, <button>) important?',
        options: ['It makes JavaScript optional', 'It improves screen-reader accessibility, keyboard navigation, and SEO', 'It disables browser caching', 'It encrypts form submissions'],
      ),
      SkillTraceQuestion(
        id: 'web_7',
        question: 'What does the HTML attribute loading="lazy" on an image do?',
        options: ['Reduces color depth to grayscale', 'Defers loading off-screen images until the user scrolls near them', 'Converts PNG to SVG', 'Prevents right-click saving'],
      ),
      SkillTraceQuestion(
        id: 'web_8',
        question: 'In responsive web design, what is a CSS media query used for?',
        options: ['Querying a SQL database', 'Applying different styles based on viewport width, orientation, or device features', 'Compressing video assets', 'Validating email addresses'],
      ),
      SkillTraceQuestion(
        id: 'web_9',
        question: 'Which HTTP header tells browsers how long a static asset can be cached locally?',
        options: ['Content-Type', 'Cache-Control', 'User-Agent', 'Referer'],
      ),
      SkillTraceQuestion(
        id: 'web_10',
        question: 'What is the main advantage of WebP or AVIF over legacy JPEG/PNG for web images?',
        options: ['Larger file sizes for sharper edges', 'Significantly smaller file sizes at comparable visual quality', 'Works only offline', 'Requires Flash Player'],
      ),
      SkillTraceQuestion(
        id: 'web_11',
        question: 'What happens when a <form> submit button is clicked without e.preventDefault() in JS?',
        options: ['Nothing happens', 'The browser performs a full-page HTTP navigation/reload to the form action URL', 'LocalStorage is cleared', 'CSS animations pause'],
      ),
      SkillTraceQuestion(
        id: 'web_12',
        question: 'In no-code tools like Webflow or Framer, what is a CMS Collection used for?',
        options: ['Managing structured dynamic content items like blog posts or job listings', 'Editing DNS MX records', 'Compiling native iOS binaries', 'Storing user passwords in plaintext'],
      ),
      SkillTraceQuestion(
        id: 'web_13',
        question: 'Which Lighthouse audit category checks HTTPS, mixed content, and vulnerable libraries?',
        options: ['Performance', 'Best Practices', 'SEO', 'Accessibility'],
      ),
      SkillTraceQuestion(
        id: 'web_14',
        question: 'What is a broken 404 link on a production landing page likely to hurt?',
        options: ['User trust, conversion rate, and search engine crawl rankings', 'RAM clock speed', 'Database ACID guarantees', 'TLS handshake version'],
      ),
      SkillTraceQuestion(
        id: 'web_15',
        question: 'Which aria attribute gives an icon-only button an accessible label for screen readers?',
        options: ['aria-hidden', 'aria-label', 'aria-sort', 'aria-colcount'],
      ),
    ],
    'Design and reels': [
      SkillTraceQuestion(
        id: 'design_1',
        question: 'In UI design, what is an "affordance"?',
        options: ['The monetary cost of building a feature', 'Visual clues in an object that indicate how it can be used or interacted with', 'The font size ratio between headings and body', 'The color gradient angle of a button'],
      ),
      SkillTraceQuestion(
        id: 'design_2',
        question: 'What is the 60-30-10 rule in color theory for digital interfaces?',
        options: ['60% dominant base color, 30% secondary tone, 10% accent color', '60% saturation, 30% brightness, 10% alpha opacity', '60% text, 30% imagery, 10% whitespace', '60 seconds video, 30 seconds audio, 10 seconds title'],
      ),
      SkillTraceQuestion(
        id: 'design_3',
        question: 'Which aspect ratio is standard for vertical social reels and Shorts?',
        options: ['16:9', '4:3', '1:1', '9:16'],
      ),
      SkillTraceQuestion(
        id: 'design_4',
        question: 'What is the minimum WCAG AA contrast ratio for normal body text against its background?',
        options: ['2.0:1', '4.5:1', '1.5:1', '10.0:1'],
      ),
      SkillTraceQuestion(
        id: 'design_5',
        question: 'What minimum touch target size is recommended for mobile buttons on Android/Material?',
        options: ['16 × 16 dp', '48 × 48 dp (at least 44 px)', '100 × 100 dp', '12 × 12 dp'],
      ),
      SkillTraceQuestion(
        id: 'design_6',
        question: 'Which colour profile should digital UI graphics and web/mobile exports use?',
        options: ['CMYK', 'sRGB', 'Pantone Spot only', 'ProPhoto Print'],
      ),
      SkillTraceQuestion(
        id: 'design_7',
        question: 'In Figma, why should designers use Auto Layout for cards and buttons?',
        options: ['To export audio files', 'So components resize and reflow cleanly when text length or screen width changes', 'To disable typography styles', 'To lock layers permanently'],
      ),
      SkillTraceQuestion(
        id: 'design_8',
        question: 'In short-form product reels, what is the "3-second hook"?',
        options: ['An audio fade-out at the end', 'Opening visuals/caption in the first 3 seconds that capture viewer attention before scrolling away', 'A 3-second black screen', 'A compression codec'],
      ),
      SkillTraceQuestion(
        id: 'design_9',
        question: 'When exporting crisp UI icons for web and scalable vector usage, which format is best?',
        options: ['BMP', 'SVG', 'TIFF', 'GIF'],
      ),
      SkillTraceQuestion(
        id: 'design_10',
        question: 'What is "visual hierarchy" in interface design?',
        options: ['Ordering layers alphabetically', 'Using size, weight, color, and spacing to guide the eye from most important to least important elements', 'Hiding secondary buttons', 'Using only one font size everywhere'],
      ),
      SkillTraceQuestion(
        id: 'design_11',
        question: 'Why should captions/subtitles always be burned in or provided on promotional reels?',
        options: ['Many mobile viewers watch social feeds muted', 'MP4 files do not support audio tracks', 'Captions reduce video resolution', 'It increases frame rate to 120fps'],
      ),
      SkillTraceQuestion(
        id: 'design_12',
        question: 'What does "kerning" adjust in typography?',
        options: ['Line height between paragraphs', 'Horizontal spacing between specific pairs of characters', 'Stroke thickness of icons', 'Page margins'],
      ),
      SkillTraceQuestion(
        id: 'design_13',
        question: 'In Figma Design Systems, what are Design Tokens / Variables used for?',
        options: ['Storing reusable color, spacing, and typography values consistently across screens', 'Paying API fees', 'Recording user clicks', 'Converting MP4 to GIF'],
      ),
      SkillTraceQuestion(
        id: 'design_14',
        question: 'Which Gestalt principle explains why items placed close together are perceived as a related group?',
        options: ['Proximity', 'Closure', 'Symmetry', 'Parallax'],
      ),
      SkillTraceQuestion(
        id: 'design_15',
        question: 'What is the purpose of safe zones in 9:16 vertical video templates?',
        options: ['Keeping key text/CTAs clear of platform UI overlays (captions, like/share icons)', 'Increasing audio volume', 'Removing metadata', 'Adding watermarks'],
      ),
    ],
    'Data': [
      SkillTraceQuestion(
        id: 'data_1',
        question: 'What is the key difference between WHERE and HAVING in an SQL query?',
        options: ['WHERE filters rows before aggregation; HAVING filters groups after aggregation', 'WHERE only works on strings; HAVING works on numeric fields', 'HAVING cannot be used with GROUP BY clauses', 'There is no difference; they are aliases'],
      ),
      SkillTraceQuestion(
        id: 'data_2',
        question: 'What does the median represent in a dataset?',
        options: ['The arithmetic average of all numbers', 'The value that separates the higher half from the lower half of sorted data', 'The most frequently occurring value in the set', 'The difference between maximum and minimum values'],
      ),
      SkillTraceQuestion(
        id: 'data_3',
        question: 'In relational databases, what guarantees ACID compliance?',
        options: ['Asynchronous, Cached, Indexed, Distributed', 'Atomicity, Consistency, Isolation, Durability', 'Active, Concurrent, Integrated, Dynamic', 'Automated, Clustered, Isolated, Dedicated'],
      ),
      SkillTraceQuestion(
        id: 'data_4',
        question: 'Which SQL JOIN returns all rows from the left table and matching rows from the right table (or NULL if no match)?',
        options: ['INNER JOIN', 'LEFT JOIN', 'CROSS JOIN', 'RIGHT JOIN'],
      ),
      SkillTraceQuestion(
        id: 'data_5',
        question: 'When calculating skewed salary or transaction metrics, why is median often preferred over mean?',
        options: ['Median is faster to spell', 'Extreme outliers strongly distort the mean, whereas median stays robust', 'Mean cannot handle integers', 'Median ignores negative numbers'],
      ),
      SkillTraceQuestion(
        id: 'data_6',
        question: 'In SQL, what does COUNT(DISTINCT user_id) compute?',
        options: ['Total number of rows including duplicates', 'Number of unique non-null user_id values', 'Sum of all user_id numbers', 'Average user_id'],
      ),
      SkillTraceQuestion(
        id: 'data_7',
        question: 'What is "null rate" in data quality auditing?',
        options: ['The proportion of missing/NULL values in a column', 'Zero-latency query execution', 'Number of deleted tables', 'Index fragmentation ratio'],
      ),
      SkillTraceQuestion(
        id: 'data_8',
        question: 'Which SQL clause is used to assign a rank or rolling sum without collapsing rows into one row per group?',
        options: ['GROUP BY', 'Window functions (OVER / PARTITION BY)', 'TRUNCATE', 'DISTINCT'],
      ),
      SkillTraceQuestion(
        id: 'data_9',
        question: 'What does ETL stand for in data engineering?',
        options: ['Execute, Test, Launch', 'Extract, Transform, Load', 'Encode, Transfer, Log', 'Evaluate, Train, Link'],
      ),
      SkillTraceQuestion(
        id: 'data_10',
        question: 'Why should duplicate primary keys be checked before loading analytics tables?',
        options: ['Duplicates inflate counts, sums, and join fan-outs silently', 'Duplicates speed up SELECT queries', 'Primary keys cannot be integers', 'Databases compress duplicates automatically'],
      ),
      SkillTraceQuestion(
        id: 'data_11',
        question: 'In Pandas/Python, what method removes rows containing missing values?',
        options: ['df.fillna()', 'df.dropna()', 'df.groupby()', 'df.describe()'],
      ),
      SkillTraceQuestion(
        id: 'data_12',
        question: 'What is a "cohort retention" analysis?',
        options: ['Sorting users alphabetically', 'Tracking how a group of users who signed up in the same period remain active over subsequent weeks/months', 'Deleting inactive rows', 'Encrypting PII columns'],
      ),
      SkillTraceQuestion(
        id: 'data_13',
        question: 'Which chart type is best suited to show trends over continuous time?',
        options: ['Pie chart', 'Line chart', 'Radar chart', 'Scatter matrix'],
      ),
      SkillTraceQuestion(
        id: 'data_14',
        question: 'What is database normalization primarily intended to reduce?',
        options: ['Data redundancy and update anomalies', 'Query execution speed', 'Disk encryption strength', 'Network bandwidth'],
      ),
      SkillTraceQuestion(
        id: 'data_15',
        question: 'In SQL, what does COALESCE(col, 0) return when col is NULL?',
        options: ['NULL', '0', 'An error', 'Empty string'],
      ),
    ],
    'Technical content': [
      SkillTraceQuestion(
        id: 'content_1',
        question: 'What is the primary objective of a "Getting Started" guide in software documentation?',
        options: ['To catalog every API parameter and internal error code', 'To guide a newcomer from zero to their first successful API call quickly', 'To explain the historical evolution of the programming language', 'To advertise enterprise pricing tiers'],
      ),
      SkillTraceQuestion(
        id: 'content_2',
        question: 'What does the Diátaxis documentation framework classify content into?',
        options: ['Tutorials, How-To Guides, Reference, and Explanation', 'Frontend, Backend, Database, and DevOps', 'Free, Pro, Enterprise, and Custom', 'Draft, In-Review, Approved, and Published'],
      ),
      SkillTraceQuestion(
        id: 'content_3',
        question: 'In API documentation, why should sample JSON responses always accompany endpoint specifications?',
        options: ['Because browsers cannot read HTTP status codes', 'To give developers an immediate visual contract of payload shapes and keys', 'To satisfy search engine crawler requirements only', 'To prevent API rate limit penalties'],
      ),
      SkillTraceQuestion(
        id: 'content_4',
        question: 'What is the difference between a Tutorial and a How-To Guide in Diátaxis?',
        options: ['A Tutorial is learning-oriented for beginners; a How-To Guide is goal-oriented for solving a specific task', 'Tutorials have no code samples', 'How-To Guides are only for managers', 'They are identical'],
      ),
      SkillTraceQuestion(
        id: 'content_5',
        question: 'Why should technical docs use active voice ("Run the command") over passive voice ("The command should be run")?',
        options: ['Passive voice is shorter', 'Active voice makes instructions clearer, direct, and unambiguous', 'Active voice hides prerequisites', 'Markdown does not support passive voice'],
      ),
      SkillTraceQuestion(
        id: 'content_6',
        question: 'What is OpenAPI (Swagger) used for?',
        options: ['Designing Figma mockups', 'Standardizing machine-readable REST API specifications for docs and SDK generation', 'Hosting static videos', 'Compressing PNG files'],
      ),
      SkillTraceQuestion(
        id: 'content_7',
        question: 'When documenting code examples, why should placeholder secrets like YOUR_API_KEY be used instead of real tokens?',
        options: ['Real tokens are shorter', 'To prevent exposing live credentials in public docs or repos', 'CURL cannot parse real tokens', 'Markdown strips alphanumeric keys'],
      ),
      SkillTraceQuestion(
        id: 'content_8',
        question: 'What makes a good Changelog / Release Note entry?',
        options: ['Vague "bug fixes" without context', 'Categorized changes (Added, Fixed, Breaking) with impact and migration steps', 'Internal employee names only', 'Raw git hashes without summaries'],
      ),
      SkillTraceQuestion(
        id: 'content_9',
        question: 'In developer guides, why is listing Prerequisites at the top valuable?',
        options: ['It saves readers time by clarifying required SDK versions, accounts, and permissions upfront', 'It increases word count', 'It replaces code snippets', 'It hides error codes'],
      ),
      SkillTraceQuestion(
        id: 'content_10',
        question: 'What should an API Error Reference section include for each error code?',
        options: ['HTTP status, error code, likely cause, and concrete remediation step', 'Only the HTTP status number', 'Stack traces from production servers', 'Developer phone numbers'],
      ),
      SkillTraceQuestion(
        id: 'content_11',
        question: 'Why is plagiarism / >30% unattributed text overlap unacceptable in technical writing?',
        options: ['It creates copyright risk, harms SEO trust, and fails authenticity checks', 'It makes files smaller', 'It speeds up builds', 'It improves readability'],
      ),
      SkillTraceQuestion(
        id: 'content_12',
        question: 'What does "progressive disclosure" mean in documentation architecture?',
        options: ['Hiding all docs behind a paywall', 'Presenting core essentials first and linking to deeper reference details as needed', 'Putting 10,000 words on the homepage', 'Deleting older versions'],
      ),
      SkillTraceQuestion(
        id: 'content_13',
        question: 'Which format is standard for lightweight developer documentation stored in Git repositories?',
        options: ['DOCX', 'Markdown (.md / .mdx)', 'BMP', 'XLS'],
      ),
      SkillTraceQuestion(
        id: 'content_14',
        question: 'Why should cURL commands in API docs always be tested before publishing?',
        options: ['To verify exact headers, URL paths, and JSON syntax actually work', 'cURL installs dependencies', 'To reset user passwords', 'Because cURL formats PDFs'],
      ),
      SkillTraceQuestion(
        id: 'content_15',
        question: 'In SaaS onboarding docs, what does "Time to First Hello World" (TTFHW) measure?',
        options: ['How quickly a new developer reaches their first working integration', 'Server CPU temperature', 'Font loading latency', 'Monthly billing cycle'],
      ),
    ],
    'AI and data science': [
      SkillTraceQuestion(
        id: 'ai_1',
        question: 'In LLMs, what is "hallucination"?',
        options: ['When a model processes visual image files instead of text', 'When a model generates factually incorrect or ungrounded statements with high confidence', 'When the GPU runs out of VRAM memory', 'When the token context length is exceeded'],
      ),
      SkillTraceQuestion(
        id: 'ai_2',
        question: 'What is the purpose of RAG (Retrieval-Augmented Generation)?',
        options: ['To compress large neural networks onto microcontrollers', 'To ground LLM outputs by dynamically retrieving relevant facts from an external knowledge base', 'To retrain model weights on every user query in real time', 'To replace tokenizers with recurrent memory'],
      ),
      SkillTraceQuestion(
        id: 'ai_3',
        question: 'What does "temperature" control in an LLM text generation request?',
        options: ['The CPU chip temperature on the inference server', 'The randomness and sampling diversity of next-token predictions', 'The maximum number of tokens returned in the response', 'The speed of network packet transmission'],
      ),
      SkillTraceQuestion(
        id: 'ai_4',
        question: 'What is an embedding vector used for in semantic search?',
        options: ['Compressing MP4 video', 'Representing text meaning numerically so semantically similar items sit close together in vector space', 'Encrypting database tables', 'Rendering CSS shadows'],
      ),
      SkillTraceQuestion(
        id: 'ai_5',
        question: 'Which metric measures what fraction of predicted positives are actually positive?',
        options: ['Recall', 'Precision', 'MSE', 'Perplexity'],
      ),
      SkillTraceQuestion(
        id: 'ai_6',
        question: 'Why must datasets be split into train, validation, and test sets?',
        options: ['To detect overfitting and evaluate generalization on unseen data', 'To double file storage usage', 'To remove headers', 'To bypass normalization'],
      ),
      SkillTraceQuestion(
        id: 'ai_7',
        question: 'In RAG pipelines, what does "chunking" refer to?',
        options: ['Deleting half the documents', 'Splitting long documents into smaller, semantically coherent passages with optional overlap before embedding', 'Lowering model temperature to 0', 'Quantizing weights to 4-bit'],
      ),
      SkillTraceQuestion(
        id: 'ai_8',
        question: 'What is "prompt injection"?',
        options: ['Faster token streaming', 'Crafting untrusted input that tricks an LLM into ignoring system instructions or leaking data', 'Increasing context window size', 'Fine-tuning with LoRA'],
      ),
      SkillTraceQuestion(
        id: 'ai_9',
        question: 'When evaluating classification on highly imbalanced data (e.g. 1% fraud), why is Accuracy misleading?',
        options: ['Predicting "not fraud" for everything yields 99% accuracy while catching 0% of fraud', 'Accuracy requires floating point hardware', 'Precision is always 100%', 'Test sets cannot be imbalanced'],
      ),
      SkillTraceQuestion(
        id: 'ai_10',
        question: 'What does "structured output / JSON mode" help achieve in LLM applications?',
        options: ['Ensures model responses conform to a predictable schema for reliable downstream parsing', 'Disables safety filters', 'Increases token cost by 10x', 'Trains a new foundation model'],
      ),
      SkillTraceQuestion(
        id: 'ai_11',
        question: 'What is "data leakage" in machine learning?',
        options: ['Storing CSVs in cloud buckets', 'Information from the test set or future target accidentally leaking into training features', 'Running out of GPU RAM', 'Using open-source libraries'],
      ),
      SkillTraceQuestion(
        id: 'ai_12',
        question: 'Which similarity metric is most commonly used to compare normalized text embeddings?',
        options: ['Cosine similarity', 'Levenshtein byte count', 'HMAC-SHA256', 'Chi-square p-value'],
      ),
      SkillTraceQuestion(
        id: 'ai_13',
        question: 'What is "few-shot prompting"?',
        options: ['Running inference with zero context', 'Providing a few input-output examples inside the prompt to guide format and reasoning', 'Training for 100 epochs', 'Pruning neural network layers'],
      ),
      SkillTraceQuestion(
        id: 'ai_14',
        question: 'In RAG evaluation, what does "faithfulness" (groundedness) measure?',
        options: ['Whether claims in the generated answer are supported by the retrieved context chunks', 'How polite the tone is', 'Network round-trip time', 'Total vocabulary size'],
      ),
      SkillTraceQuestion(
        id: 'ai_15',
        question: 'Why is a lower temperature (e.g., 0.0–0.2) preferred for deterministic evaluation/rubric tasks?',
        options: ['It reduces randomness and yields consistent, repeatable scoring outputs', 'It increases creative storytelling', 'It doubles the context limit', 'It skips tokenization'],
      ),
    ],
    'Cybersecurity & Cloud': [
      SkillTraceQuestion(
        id: 'sec_1',
        question: 'What does the Principle of Least Privilege (PoLP) require in cloud IAM?',
        options: ['Granting every developer admin access for faster debugging', 'Granting an identity only the minimum permissions needed for its specific task', 'Storing IAM keys directly inside client mobile apps', 'Disabling TLS certificates on internal endpoints'],
      ),
      SkillTraceQuestion(
        id: 'sec_2',
        question: 'Which OWASP Top 10 vulnerability occurs when untrusted user input is concatenated directly into a database query?',
        options: ['Injection (SQL/NoSQL Injection)', 'Broken Access Control only', 'Insecure Design only', 'DNS Spoofing'],
      ),
      SkillTraceQuestion(
        id: 'sec_3',
        question: 'Why should webhook endpoints verify HMAC signatures using constant-time comparison?',
        options: ['To compress the JSON payload', 'To prevent forged requests and timing side-channel attacks', 'To speed up DNS resolution', 'To bypass HTTPS'],
      ),
      SkillTraceQuestion(
        id: 'sec_4',
        question: 'What is Broken Access Control (IDOR) in a multi-tenant web app?',
        options: ['Slow CSS rendering', 'A user accessing or modifying another user\'s record simply by changing a document ID without server authorization checks', 'Missing favicon', 'Expired SSL cache'],
      ),
      SkillTraceQuestion(
        id: 'sec_5',
        question: 'Why must API secrets and private keys NEVER be committed to Git repositories?',
        options: ['Git history persists even after deletion, and secret scanners/attackers harvest exposed credentials rapidly', 'Git rejects text files', 'Secrets slow down git pull', 'JSON cannot hold strings'],
      ),
      SkillTraceQuestion(
        id: 'sec_6',
        question: 'In Firebase/Firestore security rules, what does `request.auth != null` verify?',
        options: ['That the caller is an admin', 'That the caller has a valid authenticated Firebase session (not anonymous unauthenticated traffic)', 'That the user paid escrow', 'That the password length is 12'],
      ),
      SkillTraceQuestion(
        id: 'sec_7',
        question: 'What does HTTPS (TLS) protect in transit?',
        options: ['Confidentiality and integrity of data between client and server against eavesdropping/tampering', 'Database schema design', 'Local battery life', 'Source code obfuscation'],
      ),
      SkillTraceQuestion(
        id: 'sec_8',
        question: 'What is Cross-Site Scripting (XSS)?',
        options: ['Injecting malicious executable scripts into trusted web pages viewed by other users', 'Sharing CSS stylesheets', 'Overloading a network switch', 'Sending large PDF attachments'],
      ),
      SkillTraceQuestion(
        id: 'sec_9',
        question: 'Why should custom claims (like `staffRole`) be verified server-side or via Auth tokens instead of trusting client form fields?',
        options: ['Clients can easily tamper with requests or local state; only server-issued signed tokens/claims are trustworthy', 'Client code cannot read strings', 'Firestore does not store booleans', 'Tokens are shorter'],
      ),
      SkillTraceQuestion(
        id: 'sec_10',
        question: 'What is the purpose of gitleaks in a CI/CD or pre-check pipeline?',
        options: ['Formatting Dart code', 'Scanning commits and diffs for accidentally exposed API keys, passwords, and private keys', 'Minifying images', 'Generating release notes'],
      ),
      SkillTraceQuestion(
        id: 'sec_11',
        question: 'How does rate limiting mitigate brute-force and credential-stuffing attacks?',
        options: ['By capping repeated requests per IP/user within a time window', 'By shortening passwords', 'By disabling logging', 'By exposing admin ports'],
      ),
      SkillTraceQuestion(
        id: 'sec_12',
        question: 'In cloud storage buckets (GCS/S3), what is the safest default visibility setting?',
        options: ['Public read/write for all objects', 'Private (blocked public access), granting time-limited signed URLs only when authorized', 'Public directory listing', 'HTTP without TLS'],
      ),
      SkillTraceQuestion(
        id: 'sec_13',
        question: 'What does Firebase App Check (Play Integrity) help prevent?',
        options: ['Unauthorized bots/scripts or tampered apps calling your Firebase backend APIs', 'Users changing dark mode', 'Slow internet connections', 'Missing app icons'],
      ),
      SkillTraceQuestion(
        id: 'sec_14',
        question: 'Why should passwords always be hashed with slow salted algorithms (bcrypt/Argon2) rather than plain SHA-256?',
        options: ['Salt + work factor defeat rainbow tables and slow down offline brute-force cracking', 'Plain SHA-256 is reversible', 'Bcrypt produces shorter strings for URLs', 'Argon2 encrypts emails too'],
      ),
      SkillTraceQuestion(
        id: 'sec_15',
        question: 'Under India\'s DPDP Act, what should an account deletion flow do with user PII vs statutory financial ledgers?',
        options: ['Anonymize/delete personal PII while preserving legally required immutable ledger records', 'Delete all tax invoices immediately', 'Publish user phone numbers publicly', 'Keep all raw audio forever'],
      ),
    ],
    'Digital Marketing & SEO': [
      SkillTraceQuestion(
        id: 'mkt_1',
        question: 'Which metric measures the percentage of ad clicks that result in a completed target action?',
        options: ['CPM (Cost per Mille)', 'Conversion Rate (CVR)', 'Bounce Rate', 'Impression Share'],
      ),
      SkillTraceQuestion(
        id: 'mkt_2',
        question: 'What is the purpose of UTM parameters in campaign URLs?',
        options: ['To encrypt user passwords', 'To attribute traffic and conversions accurately by source, medium, and campaign', 'To improve image resolution', 'To block search engine crawlers'],
      ),
      SkillTraceQuestion(
        id: 'mkt_3',
        question: 'Which HTML element is most critical for telling search engines the primary topic of a webpage?',
        options: ['<title> tag and primary <h1> heading', '<br> tag', '<script> tag', '<footer> tag'],
      ),
      SkillTraceQuestion(
        id: 'mkt_4',
        question: 'What does CAC stand for in growth marketing?',
        options: ['Click Ad Count', 'Customer Acquisition Cost', 'Content Audit Checklist', 'Conversion Attribution Channel'],
      ),
      SkillTraceQuestion(
        id: 'mkt_5',
        question: 'Why should duplicate URLs (e.g. with tracking params) include a rel="canonical" tag?',
        options: ['To prevent duplicate-content splitting and consolidate SEO link equity to one primary URL', 'To force 404 errors', 'To disable mobile scrolling', 'To clear browser cookies'],
      ),
      SkillTraceQuestion(
        id: 'mkt_6',
        question: 'What does CTR (Click-Through Rate) measure?',
        options: ['Clicks divided by Impressions (× 100%)', 'Revenue divided by Ad Spend', 'Refunds divided by Orders', 'Page views per minute'],
      ),
      SkillTraceQuestion(
        id: 'mkt_7',
        question: 'In Meta/Google Ads, what is ROAS?',
        options: ['Return on Ad Spend (Revenue attributed to ads / Cost of ads)', 'Rate of Annual Subscriptions', 'Reach Over Average Sessions', 'Ranking on All Searches'],
      ),
      SkillTraceQuestion(
        id: 'mkt_8',
        question: 'What is the role of a robots.txt file on a website?',
        options: ['Instructing search engine crawlers which paths should or should not be crawled', 'Storing user emails', 'Compiling CSS', 'Running A/B tests'],
      ),
      SkillTraceQuestion(
        id: 'mkt_9',
        question: 'What is A/B testing on a landing page?',
        options: ['Deleting old analytics', 'Comparing two variants (A vs B) split across live traffic to see which converts better', 'Running two databases', 'Writing copy in two languages'],
      ),
      SkillTraceQuestion(
        id: 'mkt_10',
        question: 'Why does slow mobile page speed hurt both SEO and paid ad performance?',
        options: ['Users bounce before the page loads, lowering Quality Score and organic Core Web Vitals rankings', 'Google Ads blocks HTTPS sites', 'Images cannot load on Wi-Fi', 'UTMs expire after 1 second'],
      ),
      SkillTraceQuestion(
        id: 'mkt_11',
        question: 'Which funnel stage focuses on turning existing signups into active, repeating users?',
        options: ['Awareness', 'Activation & Retention', 'Impressions', 'Cold Outreach'],
      ),
      SkillTraceQuestion(
        id: 'mkt_12',
        question: 'What is an XML Sitemap used for in SEO?',
        options: ['Helping search engines discover and index important pages efficiently', 'Styling navigation menus', 'Blocking bots', 'Tracking UPI payments'],
      ),
      SkillTraceQuestion(
        id: 'mkt_13',
        question: 'Why is an LTV:CAC ratio (e.g. ≥ 3:1) tracked closely by startups?',
        options: ['It verifies that customer lifetime value sustainably exceeds the cost to acquire each customer', 'It counts social followers', 'It measures email bounce speed', 'It tracks server uptime'],
      ),
      SkillTraceQuestion(
        id: 'mkt_14',
        question: 'What makes a high-converting CTA (Call to Action) button?',
        options: ['Clear action-oriented value ("Start Free Trial") with high visual contrast above the fold', 'Generic "Click" in low-contrast gray', 'Hidden inside a footer menu', 'Multiple competing primary CTAs stacked identically'],
      ),
      SkillTraceQuestion(
        id: 'mkt_15',
        question: 'In GA4 / product analytics, what is a "conversion event" (key event)?',
        options: ['Any tracked user action critical to business goals, like signup or checkout completed', 'Every CSS hover', 'Server boot log', 'Page scroll 1%'],
      ),
    ],
    'QA & Automation Testing': [
      SkillTraceQuestion(
        id: 'qa_1',
        question: 'What is the primary purpose of regression testing?',
        options: ['To verify that recent code changes have not broken existing functionality', 'To design the UI color palette', 'To deploy directly to production without review', 'To delete old user records'],
      ),
      SkillTraceQuestion(
        id: 'qa_2',
        question: 'Which HTTP status code indicates an unauthorized request lacking valid authentication credentials?',
        options: ['200 OK', '401 Unauthorized', '404 Not Found', '503 Service Unavailable'],
      ),
      SkillTraceQuestion(
        id: 'qa_3',
        question: 'In end-to-end UI automation, why are explicit waits preferred over fixed sleep() delays?',
        options: ['They wait only until the target element/condition is ready, reducing flakiness and execution time', 'They skip assertions', 'They disable network requests', 'They only run on iOS'],
      ),
      SkillTraceQuestion(
        id: 'qa_4',
        question: 'In the Testing Pyramid, which test layer should have the largest count and fastest feedback loop?',
        options: ['Manual exploratory QA', 'Unit tests', 'Full production E2E tests', 'Load tests only'],
      ),
      SkillTraceQuestion(
        id: 'qa_5',
        question: 'What makes a bug report immediately actionable for an engineer?',
        options: ['"App is broken" with no details', 'Clear steps to reproduce, expected vs actual result, device/OS version, and logs/screenshot', 'Only a smiley face', 'Guessing the database password'],
      ),
      SkillTraceQuestion(
        id: 'qa_6',
        question: 'What is "boundary value analysis" in test design?',
        options: ['Testing values right at, just below, and just above input limits (e.g. age 17, 18, 19)', 'Testing only the middle value', 'Skipping validation checks', 'Testing CSS borders only'],
      ),
      SkillTraceQuestion(
        id: 'qa_7',
        question: 'What is a "flaky test"?',
        options: ['A test that passes or fails inconsistently on the same code without changes', 'A test that takes 1 millisecond', 'A test for font sizes', 'A test written in TypeScript'],
      ),
      SkillTraceQuestion(
        id: 'qa_8',
        question: 'Why should payment/escrow tests use sandbox/test keys and mocked webhooks in CI?',
        options: ['To test edge cases (duplicates, failures, retries) deterministically without moving real money', 'Test keys charge real cards twice', 'CI cannot run HTTPS', 'Sandboxes disable assertions'],
      ),
      SkillTraceQuestion(
        id: 'qa_9',
        question: 'In Flutter widget testing, what does `tester.pumpAndSettle()` do?',
        options: ['Deploys to Play Store', 'Repeatedly triggers frames until all animations and microtasks finish', 'Deletes the widget tree', 'Clears Firestore'],
      ),
      SkillTraceQuestion(
        id: 'qa_10',
        question: 'What is "smoke testing" after a new build/deployment?',
        options: ['A quick check of core critical paths (login, home, checkout) to verify the build is testable', 'Running 48-hour stress tests', 'Auditing typography kerning', 'Scanning hardware fans'],
      ),
      SkillTraceQuestion(
        id: 'qa_11',
        question: 'In Playwright, why are role/test-id locators preferred over brittle CSS paths like `div > div:nth-child(4)`?',
        options: ['They reflect user-facing semantics and stay resilient when layout styling changes', 'They disable clicks', 'They only match hidden divs', 'They require jQuery'],
      ),
      SkillTraceQuestion(
        id: 'qa_12',
        question: 'What is the difference between Severity and Priority of a defect?',
        options: ['Severity is technical impact on the system; Priority is business urgency to fix', 'They are strictly identical', 'Priority is only for CSS bugs', 'Severity means how many lines of code changed'],
      ),
      SkillTraceQuestion(
        id: 'qa_13',
        question: 'Why should negative test cases (invalid input, empty fields, expired tokens) always be automated?',
        options: ['To ensure error handling and security gates reject bad states safely', 'To make tests always fail', 'To increase bundle size', 'To bypass validation'],
      ),
      SkillTraceQuestion(
        id: 'qa_14',
        question: 'What does code coverage measure, and what is its limitation?',
        options: ['% of lines/branches executed by tests; high coverage alone does not guarantee strong assertions', 'Total bugs in production', 'UI contrast ratio', 'Build duration'],
      ),
      SkillTraceQuestion(
        id: 'qa_15',
        question: 'What is "idempotency testing" for webhook handlers?',
        options: ['Replaying the exact same webhook event twice and asserting only one state change/ledger row occurs', 'Sending 0 bytes', 'Testing offline CSS', 'Deleting logs'],
      ),
    ],
    'Product & FinOps': [
      SkillTraceQuestion(
        id: 'prod_1',
        question: 'What is the difference between a leading indicator and a lagging indicator in product analytics?',
        options: ['Leading indicators predict future outcomes (e.g. activation rate); lagging indicators measure past results (e.g. monthly churn)', 'They are identical', 'Lagging indicators are always real-time', 'Leading indicators only measure revenue'],
      ),
      SkillTraceQuestion(
        id: 'prod_2',
        question: 'In Indian SaaS/marketplace billing, what is GST applied to in a platform fee model?',
        options: ['18% GST on the platform service fee', '0% on all digital services', '50% on escrow principal', 'Only on physical hardware'],
      ),
      SkillTraceQuestion(
        id: 'prod_3',
        question: 'What is the main goal of an Acceptance Criteria checklist in a PRD?',
        options: ['To define clear, testable conditions that determine when a feature is complete', 'To list employee salaries', 'To replace version control', 'To store API secrets'],
      ),
      SkillTraceQuestion(
        id: 'prod_4',
        question: 'What is an append-only financial ledger?',
        options: ['A ledger where entries are never edited or deleted; corrections are recorded as new offsetting entries', 'A spreadsheet cleared every Friday', 'A single mutable balance integer', 'A cache stored in browser cookies'],
      ),
      SkillTraceQuestion(
        id: 'prod_5',
        question: 'Why does an escrow marketplace enforce `HOLD = RELEASE + FEE + REFUND` during nightly reconciliation?',
        options: ['To guarantee zero missing, duplicated, or unallocated money across every closed transaction', 'To increase GST rate', 'To slow down payouts', 'To hide invoices'],
      ),
      SkillTraceQuestion(
        id: 'prod_6',
        question: 'What does RICE prioritization stand for in product management?',
        options: ['Reach, Impact, Confidence, Effort', 'Revenue, Income, Cost, Equity', 'Risk, Iteration, Code, Execution', 'Read, Inspect, Commit, Export'],
      ),
      SkillTraceQuestion(
        id: 'prod_7',
        question: 'In a two-sided marketplace, what is "take rate"?',
        options: ['The percentage of Gross Merchandise Value (GMV) retained by the platform as fee revenue', 'Total downloads per day', 'Server error percentage', 'Average session duration'],
      ),
      SkillTraceQuestion(
        id: 'prod_8',
        question: 'Why does TaskPulse enforce a 48-hour auto-approval timer after student submission?',
        options: ['To protect students from silent clients stalling escrow releases indefinitely while giving companies fair review time', 'To block revisions completely', 'To delete submissions', 'To double platform fees'],
      ),
      SkillTraceQuestion(
        id: 'prod_9',
        question: 'What is TDS in Indian contractor/freelancer payouts?',
        options: ['Tax Deducted at Source withheld and remitted to tax authorities per statutory rules', 'Total Daily Sales', 'Technical Design Spec', 'Transaction Delay Score'],
      ),
      SkillTraceQuestion(
        id: 'prod_10',
        question: 'Why should an MVP define non-goals explicitly in its specification?',
        options: ['To prevent scope creep and keep engineering focused on core validated user value', 'To make documents longer', 'To avoid user feedback', 'To skip QA testing'],
      ),
      SkillTraceQuestion(
        id: 'prod_11',
        question: 'What problem does a 3-tier dispute resolution workflow solve?',
        options: ['Resolves disagreements fairly—first between parties, then quality staff, then panel—while pausing auto-release', 'Automatically refunds every order without checking work', 'Bans both users immediately', 'Exposes private phone numbers'],
      ),
      SkillTraceQuestion(
        id: 'prod_12',
        question: 'In marketplace FinOps, why should high-value refunds/actions (e.g. > ₹5,000) require two approvers?',
        options: ['Dual control prevents insider mistakes or unauthorized large payouts', 'It doubles GST invoices', 'It bypasses audit logs', 'Banks disallow single signatures under ₹100'],
      ),
      SkillTraceQuestion(
        id: 'prod_13',
        question: 'What is "Time to Fill" in a project or talent marketplace?',
        options: ['Time elapsed from project funding/posting until a qualified contributor is matched and starts work', 'Time to download an APK', 'Duration of an audio file', 'Password reset expiry'],
      ),
      SkillTraceQuestion(
        id: 'prod_14',
        question: 'Why does "disintermediation" (sharing phone/UPI off-platform) hurt marketplace safety?',
        options: ['Payments move outside escrow protection, breaking verification, insurance, and dispute resolution', 'Chat messages load slower', 'Students earn higher ratings', 'Icons disappear'],
      ),
      SkillTraceQuestion(
        id: 'prod_15',
        question: 'What is a "North Star Metric"?',
        options: ['The single core metric best capturing long-term value delivered to users (e.g. verified approved projects)', 'Total lines of code written', 'Daily server restarts', 'Number of Jira tickets opened'],
      ),
    ],
  };

  static const Map<String, int> correctIndices = {
    // Coding and APIs
    'code_1': 0, 'code_2': 1, 'code_3': 1, 'code_4': 1, 'code_5': 1,
    'code_6': 1, 'code_7': 1, 'code_8': 1, 'code_9': 1, 'code_10': 1,
    'code_11': 1, 'code_12': 1, 'code_13': 1, 'code_14': 1, 'code_15': 1,
    // Web and no-code
    'web_1': 1, 'web_2': 1, 'web_3': 0, 'web_4': 1, 'web_5': 1,
    'web_6': 1, 'web_7': 1, 'web_8': 1, 'web_9': 1, 'web_10': 1,
    'web_11': 1, 'web_12': 0, 'web_13': 1, 'web_14': 0, 'web_15': 1,
    // Design and reels
    'design_1': 1, 'design_2': 0, 'design_3': 3, 'design_4': 1, 'design_5': 1,
    'design_6': 1, 'design_7': 1, 'design_8': 1, 'design_9': 1, 'design_10': 1,
    'design_11': 0, 'design_12': 1, 'design_13': 0, 'design_14': 0, 'design_15': 0,
    // Data
    'data_1': 0, 'data_2': 1, 'data_3': 1, 'data_4': 1, 'data_5': 1,
    'data_6': 1, 'data_7': 0, 'data_8': 1, 'data_9': 1, 'data_10': 0,
    'data_11': 1, 'data_12': 1, 'data_13': 1, 'data_14': 0, 'data_15': 1,
    // Technical content
    'content_1': 1, 'content_2': 0, 'content_3': 1, 'content_4': 0, 'content_5': 1,
    'content_6': 1, 'content_7': 1, 'content_8': 1, 'content_9': 0, 'content_10': 0,
    'content_11': 0, 'content_12': 1, 'content_13': 1, 'content_14': 0, 'content_15': 0,
    // AI and data science
    'ai_1': 1, 'ai_2': 1, 'ai_3': 1, 'ai_4': 1, 'ai_5': 1,
    'ai_6': 0, 'ai_7': 1, 'ai_8': 1, 'ai_9': 0, 'ai_10': 0,
    'ai_11': 1, 'ai_12': 0, 'ai_13': 1, 'ai_14': 0, 'ai_15': 0,
    // Cybersecurity & Cloud
    'sec_1': 1, 'sec_2': 0, 'sec_3': 1, 'sec_4': 1, 'sec_5': 0,
    'sec_6': 1, 'sec_7': 0, 'sec_8': 0, 'sec_9': 0, 'sec_10': 1,
    'sec_11': 0, 'sec_12': 1, 'sec_13': 0, 'sec_14': 0, 'sec_15': 0,
    // Digital Marketing & SEO
    'mkt_1': 1, 'mkt_2': 1, 'mkt_3': 0, 'mkt_4': 1, 'mkt_5': 0,
    'mkt_6': 0, 'mkt_7': 0, 'mkt_8': 0, 'mkt_9': 1, 'mkt_10': 0,
    'mkt_11': 1, 'mkt_12': 0, 'mkt_13': 0, 'mkt_14': 0, 'mkt_15': 0,
    // QA & Automation Testing
    'qa_1': 0, 'qa_2': 1, 'qa_3': 0, 'qa_4': 1, 'qa_5': 1,
    'qa_6': 0, 'qa_7': 0, 'qa_8': 0, 'qa_9': 1, 'qa_10': 0,
    'qa_11': 0, 'qa_12': 0, 'qa_13': 0, 'qa_14': 0, 'qa_15': 0,
    // Product & FinOps
    'prod_1': 0, 'prod_2': 0, 'prod_3': 0, 'prod_4': 0, 'prod_5': 0,
    'prod_6': 0, 'prod_7': 0, 'prod_8': 0, 'prod_9': 0, 'prod_10': 0,
    'prod_11': 0, 'prod_12': 0, 'prod_13': 0, 'prod_14': 0, 'prod_15': 0,
  };
}
