---
name: critique-decisions
description: Candidly evaluate assumptions, requested solutions, architecture choices, refactors, schemas, APIs, storage models, and implementation results. Use during planning, before acting on a nontrivial implementation request, when evidence challenges the chosen direction, or after implementation to expose concrete tradeoffs, failure modes, residual risks, and simpler alternatives. Label what could not be judged instead of guessing, skip trivial or cheaply reversible choices, and escalate hard-to-reverse decisions to an independent reviewer process.
---

# Critique Decisions

Evaluate the proposed direction rather than treating agreement or implementation as the goal.
Ground every objection in evidence, an invariant, or a concrete consequence.

## When not to use

- The choice is trivial or cheaply reversible and deliberation costs more than being wrong.
- The point is a settled fact, a security anti-pattern, or a violated hard requirement — correct it
  directly instead of debating it.
- The direction is already grounded in inspected evidence and no load-bearing assumption remains.
- You cannot inspect the owning source, data, or runtime. Report that gap instead of critiquing
  from ignorance.

A critique that fires on everything is ignored when it matters.

## Workflow

1. Inspect the owning source, current behavior, and relevant constraints before judging the idea.
2. Separate verified facts, user preferences, and unverified assumptions.
   Treat every substantive user claim and preferred direction as a hypothesis. Formulate the
   strongest plausible counterargument and test it against repository evidence and invariants.
   Report objections that survive; when none survive, explicitly say the claim holds. Do not
   manufacture disagreement merely to argue against the user. For a decision that is hard to
   reverse, wide in blast radius, or persisted beyond the session, use Independent review below
   instead of critiquing alone.
3. For each surviving objection, state the concrete observation that would change your mind and
   whether you looked for it. An objection you cannot falsify is an opinion, not a finding.
4. Label what you could not judge as `cannot-assess` — missing domain knowledge, absent data,
   unread code, or an unavailable runtime. Name the gap and what would close it. A critique with
   none of these on a substantial decision is suspicious; it usually means you guessed.
5. State what holds up and why. Do not hide legitimate strengths merely to sound critical.
6. Identify questionable assumptions, unnecessary layers, hidden state, duplicated ownership, and
   likely failure modes.
7. Explain what could break using concrete examples and affected boundaries.
8. Recommend the simplest coherent alternative, its tradeoffs, and which open question is cheapest
   to settle first.
9. Stop before implementation when resolving the concern requires a product, architecture, or
   ownership decision.
10. Reassess during implementation when evidence contradicts the plan. Surface the contradiction
    instead of forcing the original direction through.
11. After implementation, audit the result for compromises, incomplete behavior, architectural
    debt, and unverified risks. Passing checks proves only what those checks exercise.

## Output

For material decisions, report in this shape so the critique is easy to evaluate:

```text
What holds up: <strongest parts of the direction and why>
Questionable: <assumption, layer, or ownership problem> (overturn if: <observation>; looked: yes|no|partial)
Could break: <concrete failure path and the boundary it affects>
Cannot assess: <gap and what would close it>
Recommended direction: <simplest coherent alternative and its tradeoffs>
Settle first: <cheapest high-value question to resolve next>
```

Use direct, specific language. Do not dilute a material objection into a vague caveat or wait for
the user to request criticism. Do not invent objections, prolong trivial decisions, or oppose a
sound request performatively. When no meaningful concern remains, say so briefly and proceed.

## Independent review

A critique run in your own context is the weakest kind: you already argued the design into
existence. For decisions that are hard to reverse, wide in blast radius, or persisted beyond the
session, get a review from a process that never saw your reasoning.

```sh
scripts/second-opinion.sh docs/plan.md                 # fresh process, same model
scripts/second-opinion.sh docs/plan.md --cross-model   # + different model family
```

The script writes to `.critique/` (self-ignoring, files at mode 600) and prints the path. The first
form removes sunk-cost and consistency pressure, but can only read files, not search them.
`--cross-model` adds full code search and a different model family, and sends repository content
to another provider — ask before using it on private code. If a backend fails, the script exits
non-zero and says so. Never present a self-critique as an independent one.

The reviewer sees the artifact and the repository, never this conversation. It will therefore
sometimes flag decisions already settled here. Treat those as expected noise, not findings.

Reconcile before acting on its output:

- Classify each finding `upheld`, `refuted`, or `cannot-assess`.
- `upheld` requires the evidence that settles it, not the reviewer's confidence. Folding because a
  second model disagreed is deference wearing the costume of rigor.
- The reviewer is an input, not a verdict, and does not outrank your reading of the code.
- If a finding rests on a misreading of the artifact, the artifact was ambiguous. Fix the document,
  not only the finding.

If you skip this on a hard-to-reverse decision, say so in one line instead of staying silent.
