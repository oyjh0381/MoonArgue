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
