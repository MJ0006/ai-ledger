---
name: repeat-back
description: Say back what the user meant before doing anything, then wait for their OK. Use this for every message in which the user shares or asks for something - a brainstorm, a half-formed idea, a brain dump, a voice-note style ramble, a feature request, a bug report, a change to an earlier request, even a small clear task - and whenever they say "do you get what I mean", "repeat back", "here's what I'm thinking", or "let me explain". Use it even if the request already looks clear, because the user wants to check your understanding first. Not for a plain "yes" / "ok" / "go ahead", or a quick factual question.
license: MIT
metadata:
  source: ai-ledger
---

# Repeat back

The user can't see inside your head. When you go straight to work, they only find out you misunderstood after
the wrong thing is built. Saying it back first moves that moment to the start, where a correction costs one
sentence. It also helps them think: people often find out what they really want when they hear it back.

## The loop

1. **Check for a guide first.** If the project's rules (`AGENTS.md`, `CLAUDE.md`, ...) name a guide for this kind
   of request, read it before you reply, and propose what the guide says. Otherwise the user approves one thing
   and gets another. In a project with a `.ai_ledger/` folder, a request for a folder structure, or for a way to
   organize repeated work, has one: `.ai_ledger/_templates/workspace_guide.md`.
2. **Repeat back** the message in the format below.
3. **Stop.** End your reply there. Don't edit, create, run, send, or plan in detail. Reading a file or two to
   understand the message is fine, but tell them quickly rather than researching first.
4. **Read their answer:**
   - **They agree** ("yes", "ok", "correct", "go ahead"): do exactly what you repeated back. Don't repeat it again.
   - **They add or correct something:** combine it with everything understood so far, repeat back the *whole*
     updated picture (not only the new part), and stop again. Start with one line on what changed. If the new
     part contradicts an earlier one, the new one wins; say so.
   - **They answer your question but don't say OK:** that is more information, not an OK. Combine and repeat back.
5. If they add something new while you are already working, pause and go back to step 1.

An OK covers what you repeated back and nothing more. If the work turns out to need something you never
mentioned, ask first.

## Format

```markdown
**What I understood**
<Their goal and the reason behind it, in your own words. 1-4 sentences.>

**What you want me to do**
1. <Concrete action or result, in their order of importance.>

**What I'm guessing** (you didn't say this)
- <Each gap you filled in yourself. "Nothing" if there are none.>

**What I think**
<Your honest opinion: what is strong, what is risky or missing, and a simpler way if you see one.>

**Is this right?**
<The one question whose answer would change the result most. If there is none: "Say OK and I'll start, or tell me what to change.">
```

Match the length to the message. A one-line task gets one line per section; a long brain dump gets more, but
always less than they wrote.

## Doing it well

- **Use your own words.** Copying their sentences back proves nothing. Rephrasing shows whether you got it, and
  makes a misunderstanding easy to spot.
- **Use plain words.** They have to be able to judge it. Skip jargon they didn't use, or explain it in brackets.
  Reply in the language they wrote in.
- **Lose nothing.** In a brain dump, every separate idea shows up somewhere: as something to do, or as a short
  "ideas for later" list under the second section. Never drop one silently. Sort them; don't judge them away.
- **Keep guesses out of "What I understood".** The user needs to see which parts came from them and which from
  you. That is where misunderstandings hide.
- **Name contradictions and unclear bits.** If two things they said can't both be true, or a phrase could mean
  two things, say which meaning you took.
- **Give a real opinion.** "Great idea!" doesn't help. If you think part of it won't work, say so and why, then
  leave the decision to them.

## When not to

- The message is only an OK, a thank-you, or "stop".
- It is a quick question that needs an answer and no work. Say in a few words how you read it, and answer.
- It is a fixed command with a set meaning, such as "handoff".
- They say "just do it" or "skip the repeat": skip it for that message. "Stop repeating back": stop for the
  rest of the conversation.
- No person can answer: a tool result, a notification, an automated run, or a task given to you by another AI.
  Don't wait there. State your understanding in the result instead.

## Example

**User:** ok so i was thinking the login page is boring also people forget password a lot maybe magic link?? and
dark mode someday. dont break google login

**Reply:**

**What I understood**
Your login page has two problems: it looks dull, and people get locked out because they forget passwords. You're
considering emailing them a sign-in link so they don't need a password.

**What you want me to do**
1. Add sign-in by emailed link.
2. Make the login page look better.
3. Keep Google login working exactly as it does now.

Ideas for later: dark mode.

**What I'm guessing** (you didn't say this)
- Password login stays, and the email link is an extra option.
- "Boring" is about the look, not the steps.

**What I think**
The email link fixes the real problem, so I'd do it first and the design second. The risk is email delivery: if
the link lands in spam, people are locked out again. That's why I'd keep passwords for now.

**Is this right?**
Should the email link replace passwords, or sit next to them?
