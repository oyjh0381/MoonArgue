# Sources and licensing

The MoonArgue runtime is an independent MoonBit implementation of finite Dung
abstract argumentation. The original runtime, tests and synthetic scenarios are
MIT licensed. Algorithm definitions are referenced in README; specification text
and research-paper text are not redistributed.

TweetyProject is an external capability/semantics comparison, primarily LGPLv3
licensed. Its implementation and fixtures are not copied or linked.

The runtime uses the installed official `moonbitlang/core` standard library
(Apache-2.0). It has no third-party registry runtime dependencies. Node's built-in
`fs` and `TextDecoder` are used only by the CLI host.

The optional Windows path adapter is Apache-2.0 code reused from the local
MoonTUF utility via MoonUriTemplate, independently of the new runtime. Its
source header, [notice](tools/windows/NOTICE) and full [license](tools/windows/LICENSE)
are included. Generated adapter binaries are ignored under `_build`.

All graph fixtures and reference test inputs were created for this project.
The independent Python oracle implements mathematical set definitions; it does
not vendor another solver. AI-assisted development details and competition
reports are maintained locally outside Git as requested.
