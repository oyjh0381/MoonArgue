# Request protocol

Requests are strict JSON objects with integer version=1. Duplicate keys,
unknown fields, wrong types and fractional limits are rejected. Supply either
framework or source plus inputFormat, never both.

```json
{"version":1,"operation":"query","semantics":"preferred","argument":"a","framework":{"arguments":["a","b"],"attacks":[["a","b"],["b","a"]]}}
```

A framework has arguments (unique string identities) and attacks (source/target
string pairs). APX edges can precede declarations, but all endpoints must be
declared. Self attacks are valid; duplicate edges have set semantics. Identity
order follows declarations; no normalization or entity matching occurs.

| Operation | Additional fields | Behavior |
| --- | --- | --- |
| solve | semantics?, limits?, strategy? | Extensions and acceptance summary |
| select | semantics?, limits?, required?, forbidden?, argument?, rank?, members? | Index, filter, count and retrieve solutions |
| query | argument, semantics?, limits?, strategy? | Both acceptance modes and evidence |
| decide | argument, mode, semantics?, limits? | One mode; stops on decisive witnesses |
| grounded | none | Labels, defence witnesses and ranks |
| analyze | none | Components, cycles and grounded evidence |
| explain | argument, semantics?, limits? | Acceptance and bounded structural evidence |
| audit | members, semantics?, limits? | Validate an extension |
| defence | argument, members | Defence witnesses for each attacker |
| reach | argument, reverse? | Directed reachability including source |
| convert | outputFormat | json/apx/tgf/dot source text |
| patch | changes | Atomic ordered edit transaction |
| compare | other, semantics?, limits? | Identity-based revision comparison |
| condition | required, forbidden, semantics?, limits? | Select original-semantic extensions |
| compare-semantics | rightSemantics, semantics?, limits? | Compare semantic families |
| certificate | none | Portable grounded certificate |
| verify-certificate | claim | Check labels and well-founded ranks |
| verify-family | claim, limits? | Check extension soundness/completeness |
| review-labelling | claim | Check complete/stable/grounded labels |

Semantics accepts grounded, complete, preferred, stable, semi-stable, stage and ideal, and defaults to grounded. Mode is credulous or skeptical. Members and
hypotheses contain unique identities. Strategy is direct/components and applies
only to solve/query. Other is a framework object, not a path. Comparisons give
each side independent search limits.

Search limits: maxArguments 0–256 (default 128), maxSteps 1–100,000,000 (default
1,000,000), maxExtensions 1–100,000 (default 10,000). The argument cap applies
to the entire framework/component requiring enumeration, including nodes already
settled by grounded. Enumeration is skipped when grounded itself is stable.
Steps charge DFS, maximality comparisons and component products; construction,
sorting and grounded preprocessing are separate. Preferred and semi-stable intermediate complete candidates, and stage conflict-free candidates, count toward maxExtensions. Range construction is preprocessing; maximality comparisons are charged. Ideal requires a complete preferred basis.

Optional buildLimits has maxArguments, maxAttacks, maxIdentityUnits and
maxTotalIdentityUnits. These may lower the README hard caps. JSON checks array
caps before constructing the graph; APX/TGF apply global source bounds and
check custom graph limits after parsing. Indexed callers can use create_framework.

Success has version=1, ok=true, complete and result. Expected input errors have
ok=false, complete=false and an E-prefixed code/message. Negative business
conclusions (verdict=no or valid=false) are completed computations, not transport
errors. A decisive query can have complete=true and searchCompletion=witness-found:
the decision is proven, the extension family is not exhaustive. No extensions
uses no-extensions instead of vacuous skeptical acceptance. Partial preferred, semi-stable, stage and ideal families are withheld.

CLI options mirror fields. --members/--required/--forbidden/--build-limits take
JSON values; --claim/--changes/--other take readonly paths. Primary input is a
file or stdin (-); stdin cannot supply two documents. No input file is edited.
The caller can explicitly redirect stdout.

CLI jsonl emits one envelope containing result.jsonl and a summary. Record
errors exit 1; otherwise unresolved searches exit 2. JsonlSession withholds
output until finish and latches aggregate failures. JsonlFramer preserves
UTF-16 code units across text chunks; byte decoding belongs to the host.
Budgets are per request, not aggregate wall-clock guarantees. Input accounting
reserves one terminator per physical line, including a nonterminated final line.

TGF is identity-only and rejects display/edge labels. APX supports arg/att,
percent line comments, ASCII bare identifiers and single-quoted Unicode names
with quote/backslash escapes. DOT is output-only. JSON uses deterministic
MoonBit string key ordering and normalized number representations; it does not
claim RFC 8785 conformance. Output and input size limits are independent.

## Select

```json
{"version":1,"operation":"select","semantics":"preferred","framework":{"arguments":["a","b"],"attacks":[["a","b"],["b","a"]]},"required":["a"],"argument":"a","members":["b"],"rank":"0"}
```

The result has count "1", supportCount "1", both verdicts "yes", extension
["a"], nearest ["a"] and changes 2. All options below can be combined.

- required and forbidden select original extensions with every required
  argument and no forbidden argument. Both default to empty. Overlap, duplicate
  identities in one list and unknown names are errors. In the library,
  `ExtensionIndex::restrict` returns a new view and preserves the original.
- argument requests supportCount (extensions containing that argument)
  and both acceptance modes. These are exact counts, with no assumed probability.
- rank is a zero-based decimal string of 1–30,103 digits, no leading zeros
  except "0". CLI accepts --rank. Out-of-range returns extension null.
  Weak components are ordered by smallest original index. Within each,
  use local solver order after filtering. The last factor changes fastest.
  Rank depends on identities, declaration order, solver version and conditions.
- members is a baseline, even if inconsistent. nearest minimizes the number
  of additions plus removals (changes). Ties return the lowest rank.
  With members, memberRank is that baseline's decimal rank in the filtered
  index, or null if absent or unknown. nearestCount counts all tied minima.
  If argument is also supplied, nearestSupportCount counts minima containing
  that argument. Both counts are decimal strings, "0" for no extensions and
  null for an unfinished search. On the example above they are "1" and "1",
  while memberRank is null. The rank belongs to this exact index.

Counts are decimal strings. An empty family gives count "0", no-extensions,
and null for requested extension, nearest and changes. An empty graph has
one empty extension, so rank "0" yields []. If the search was truncated,
count, requested counts and selections are null, verdicts are unknown,
complete is false and the CLI exits 2. Check completion before using an index.

The index uses the original semantics within each weak component. No attack
crosses components, so each admissibility and defence test is local. A strict
increase in a set or its range is possible exactly when some factor can be
strictly increased while leaving the others fixed. The preferred intersection
and its greatest admissible subset also decompose. Counts multiply and edit
distances add. No independence is assumed between SCCs sharing an attack.

With component sizes nᵢ and kᵢ local answers, an index retains O(V + Σ kᵢ
ceil(nᵢ/32)) words beyond the graph and search workspace. Building support
metadata, filtering and minimizing distance each take O(V + Σ nᵢ kᵢ) work
after local solving. An acceptance query uses a constant number of lookups.
Support count divides the full count by the local factor size and multiplies
by local hits. Rank lookup scans the components and lifts one selection each.
Big integer arithmetic and decimal conversion add costs depending on bit length.

All search operations distinguish a valid graph exceeding maxArguments
(argument-limit, exit 2) from invalid limit values or construction failures
(exit 1). For select, maxSteps is shared across local search and one step
per stored factor. maxExtensions caps candidates per search and the sum of
retained choices in factors with more than one alternative. Singleton factors
need no branching quota. The potentially much larger product is never stored.
Index post-processing and lookup do not consume DFS steps.
