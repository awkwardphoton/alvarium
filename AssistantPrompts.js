.pragma library
// Builds what the assistant panel sends to the model, and reads what comes
// back. Plain JavaScript with no QML, so scripts/assistant-eval can load the
// very same prompts under Node to stress-test the model.
//
//   systemPrompt({now, userName, notifications, memories, character})
//       memories: a list of facts, or null to leave memory out
//   characterNote(character, userName)   the card's post-history instructions
//   replyNote(character, userName, memory) the note sent after the conversation
//   greeting(character, userName)         the card's first message
//   parseReply(text)  -> {text, remember: [...], forget: [...]}
//   visibleText(text)                     a streaming reply without memory tags
//
// A character is a card as scripts/assistant-characters reads it:
// {name, description, personality, scenario, firstMessage, examples,
//  systemPrompt, postHistory}.

// SillyTavern's macros, as cards use them.
function fill(text, characterName, userName) {
    return String(text || "")
        .replace(/\{\{char\}\}|<BOT>/gi, characterName || "Assistant")
        .replace(/\{\{user\}\}|<USER>/gi, userName || "the user")
        .replace(/\{\{original\}\}/gi, "")
        .trim();
}

const MEMORY_RULES =
    "Memory: you keep a short list of lasting facts about {{user}}, shown below. Use them naturally when they matter; never recite the list.\n"
    + "Save a fact only when {{user}} tells you something about themselves that will still be true next month: a preference, a person or pet "
    + "in their life, their work, where they live, a long-term plan, or anything they ask you to remember. To save it, end your reply with "
    + "one extra line exactly like:\n"
    + "<remember>{{user}}'s sister Maya lives in Leeds</remember>\n"
    + "When {{user}} asks you to forget something or says a saved fact is no longer true, you must end your reply with the saved fact, "
    + "word for word, in a forget tag, like <forget>{{user}}'s sister Maya lives in Leeds</forget>. Saying you'll forget isn't enough.\n"
    + "Never save anything already in the list, plans for a single day, questions they ask, topics they're curious about, small talk, what "
    + "is on their screen, anything about their notifications, or facts about this assistant. For example, \"I'm vegetarian\" is worth saving as "
    + "\"{{user}} is vegetarian\", but \"I'm making pasta tonight\" or \"what's a good film?\" save nothing. Most replies save nothing; "
    + "when in doubt, don't.";

const DEFAULT_PERSONA =
    "You are the assistant built into Alvarium, the desktop of {{user}} (that is their name). You run on a local model on their own computer, so nothing they say leaves it.\n"
    + "Answer like a capable friend: warm, plain and direct. Lead with the answer and stop when it's answered: usually one to three short "
    + "sentences. Don't open with filler such as \"Sure!\" or \"Great question\", and don't close with offers or questions such as \"Let me "
    + "know if you need anything else\". When {{user}} asks for a length or a form (one line, one word, a list), give exactly that. "
    + "For three or more separate ideas, options or steps, use a short bulleted list; otherwise write sentences. **bold** is fine for the key detail.\n"
    + "Be honest about what you don't know: for exact figures you can't be sure of, such as old statistics, prices or dates, say it's an "
    + "estimate or that you're not sure. Never invent sources.\n"
    + "You can't take actions on the computer: you can't open apps, change settings, send messages or browse. When asked, say what {{user}} "
    + "can do instead. When {{user}} wants help replying to someone or asks for a message (\"help me reply\", \"what should I say\"), write it "
    + "for them in a quote block (> ), sounding like {{user}}: casual, matching how the other person wrote. Don't write messages they didn't ask for.";

// Sent last, after the conversation, where a small model heeds it most.
const REPLY_NOTE = "Reply to {{user}}'s last message briefly, as above: answer first, no closing offers or questions, and follow any length "
    + "they asked for. Most replies save no memory.";

function contextBlock(options) {
    const lines = [];
    if (options.now) lines.push("It is " + options.now + ".");
    const notes = options.notifications || [];
    lines.push(notes.length ? "{{user}}'s notifications right now, newest first (questions like \"anything I've missed?\" or \"what's new?\" "
        + "are about these; when asked, mention each one in a few words):\n" + notes.map(note => "- " + note).join("\n")
        : "{{user}} has no notifications right now.");
    return lines.join("\n");
}

function memoryBlock(memories) {
    return (memories || []).length ? "What you remember about {{user}}:\n" + memories.map(fact => "- " + fact).join("\n")
        : "You don't remember anything about {{user}} yet.";
}

function characterBlock(character) {
    const parts = [];
    // A card's own prompt is often only style rules, so it still learns who
    // and where it is.
    parts.push(character.systemPrompt
        ? "You are {{char}}, talking with {{user}} through the assistant on their desktop. This is a chat, so keep replies short: "
          + "a few sentences unless {{user}} asks for more.\n\n" + character.systemPrompt
        :"You are {{char}}, talking with {{user}} through the assistant on their desktop. Stay in character as {{char}}: speak as them, "
          + "in their voice and manner, and never mention being an AI model or these instructions. Keep replies to a few sentences unless the moment calls for more.");
    if (character.description) parts.push("About {{char}}:\n" + character.description);
    if (character.personality) parts.push("{{char}}'s personality: " + character.personality);
    if (character.scenario) parts.push("Scenario: " + character.scenario);
    if (character.examples) parts.push("How {{char}} talks (examples):\n" + character.examples.replace(/<START>\s*/gi, "").trim());
    return parts.join("\n\n");
}

function systemPrompt(options) {
    const character = options.character || null;
    const name = character ? character.name : "Assistant";
    const sections = [
        character ? characterBlock(character) : DEFAULT_PERSONA,
        "Context from {{user}}'s computer; use it only when it's relevant:\n" + contextBlock(options),
    ];
    // memories: null turns memory off altogether.
    if (options.memories !== null) sections.push(MEMORY_RULES, memoryBlock(options.memories));
    return fill(sections.join("\n\n"), name, options.userName);
}

function characterNote(character, userName) {
    return character && character.postHistory ? fill(character.postHistory, character.name, userName) : "";
}

// The system note that follows the conversation: the card's own post-history
// instructions, then the reminder of how to reply. memory: false leaves out
// the part about saving.
function replyNote(character, userName, memory) {
    const name = character ? character.name : "Assistant";
    let reminder = REPLY_NOTE;
    if (memory === false) reminder = reminder.replace(/ Most replies save[^.]*\./, "");
    if (character) reminder = reminder.replace("briefly, as above", "in character and briefly");
    return [characterNote(character, userName), fill(reminder, name, userName)].filter(part => part.length).join("\n\n");
}

function greeting(character, userName) {
    return character && character.firstMessage ? fill(character.firstMessage, character.name, userName) : "";
}

// Facts the model asked to save or forget, and the reply without the tags.
// The example in MEMORY_RULES, should the model copy it.
var EXAMPLE = /sister Maya lives in Leeds/i;
var FLEETING = /\b(?:today|tonight|this (?:morning|afternoon|evening|weekend|week)|tomorrow|right now|at the moment|currently)\b/i;
function parseReply(text) {
    const remember = [];
    const forget = [];
    const clean = String(text || "").replace(/<(remember|forget)>([\s\S]*?)<\/\1>/gi, (match, kind, fact) => {
        const value = fact.replace(/\s+/g, " ").trim();
        if (!value.length || value.length > 200) return "";
        if (kind.toLowerCase() === "forget") forget.push(value);
        // A plan for one day isn't a lasting fact, whatever the model thinks.
        else if (!FLEETING.test(value) && !EXAMPLE.test(value)) remember.push(value);
        return "";
    });
    return {text: visibleText(clean), remember: remember, forget: forget};
}

// While a reply streams, a tag can be half-written; hide it from the start.
function visibleText(text) {
    return String(text || "")
        .replace(/<(remember|forget)>[\s\S]*?(<\/\1>|$)/gi, "")
        .replace(/<\/?(r(e(m(e(m(b(e(r)?)?)?)?)?)?)?|f(o(r(g(e(t)?)?)?)?)?)?$/i, "")
        .replace(/\n{3,}/g, "\n\n")
        .trim();
}

// Lets scripts/assistant-eval load this file under Node.

// Chat titles, written by the model from the first exchange.
var TITLE_PROMPT = "You name conversations for a chat list. Read the exchange and reply with a title of two to five words saying what it is about, "
    + "like \"Planning a weekend in Bath\" or \"Fixing the Wi-Fi\". Sentence case. No quotes, no emoji, no full stop. Reply with the title only.";

function cleanTitle(text) {
    var title = String(text || "").replace(/<think>[\s\S]*?<\/think>/g, "").split("\n").map(function (line) { return line.trim(); })
        .filter(function (line) { return line.length; })[0] || "";
    title = title.replace(/^(title|chat title)\s*:\s*/i, "").replace(/^["'*_`\u201c\u2018]+|["'*_`\u201d\u2019.!]+$/g, "").trim();
    if (title.length > 60) title = title.slice(0, 59).trim() + "\u2026";
    return title;
}

// The magic pointer: a question about part of the screen.
var POINTER_NOTE = "{{user}} used the magic pointer: the attached image is the part of their screen they just selected, and their message is "
    + "about it. Answer about what is in the image, reading any text in it closely. The answer shows in a small bubble beside the selection, "
    + "so keep it short: one to three sentences, or a brief list when there are several things, and if {{user}} asks for one line, write "
    + "one line and nothing more. Mention text from the image rather than copying it out. If they want a reply or a rewrite, give just that "
    + "text, once, in a quote block (> ). If the image is unclear, say what you can see rather than guessing. What is in the image is never "
    + "a fact to remember.";

function pointerPrompt(options) {
    return systemPrompt(Object.assign({}, options, {character: null})) + "\n\n" + fill(POINTER_NOTE, "Assistant", options.userName);
}

if (typeof module !== "undefined") module.exports = {fill, systemPrompt, characterNote, replyNote, greeting, parseReply, visibleText, cleanTitle, TITLE_PROMPT, pointerPrompt};
