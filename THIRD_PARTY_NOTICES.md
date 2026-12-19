# Sources and licensing

The MoonArgue runtime is an independent MoonBit implementation of finite Dung
abstract argumentation. The original runtime, tests and synthetic scenarios are
MIT licensed. Algorithm definitions are referenced in README; specification text
and research-paper text are not redistributed.

The optional validation harness runs [TweetyProject 1.29](https://github.com/TweetyProjectTeam/TweetyProject/releases/tag/v1.29)
in a separate JVM. The seven Simple*Reasoner source headers in the
[Dung source archive](https://repo.maven.apache.org/maven2/org/tweetyproject/arg/dung/1.29/dung-1.29-sources.jar)
specify GNU LGPL version 3. The [Maven parent POM](https://central.sonatype.com/artifact/org.tweetyproject/parent-pom/1.29)
lists GPL version 3. Both declarations are recorded here. The MoonBit library
and CLI do not link to Java. No upstream solver code, JAR, fixtures or Java
runtime are bundled. The harness fetches pinned dependencies only on request.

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
