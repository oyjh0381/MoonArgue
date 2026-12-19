// Optional, out-of-process validation only. No solver code is redistributed.
import java.util.*;
import org.tweetyproject.arg.dung.syntax.*;
import org.tweetyproject.arg.dung.reasoner.*;

public class TweetyOracle {
    public static void main(String[] args) {
        var input = new Scanner(System.in);
        var solvers = new LinkedHashMap<String, AbstractExtensionReasoner>();
        solvers.put("grounded", new SimpleGroundedReasoner());
        solvers.put("complete", new SimpleCompleteReasoner());
        solvers.put("preferred", new SimplePreferredReasoner());
        solvers.put("stable", new SimpleStableReasoner());
        solvers.put("semi-stable", new SimpleSemiStableReasoner());
        solvers.put("stage", new SimpleStageReasoner());
        solvers.put("ideal", new SimpleIdealReasoner());
        while (input.hasNextInt()) {
            int id = input.nextInt(), n = input.nextInt(), m = input.nextInt();
            var graph = new DungTheory();
            var nodes = new Argument[n];
            for (int i = 0; i < n; i++) {
                nodes[i] = new Argument("a" + i);
                graph.add(nodes[i]);
            }
            for (int j = 0; j < m; j++)
                graph.addAttack(nodes[input.nextInt()], nodes[input.nextInt()]);
            for (var entry : solvers.entrySet()) {
                long start = System.nanoTime();
                var family = entry.getValue().getModels(graph);
                long elapsed = System.nanoTime() - start;
                var runtime = Runtime.getRuntime();
                long used = runtime.totalMemory() - runtime.freeMemory();
                var result = new StringJoiner(",", "[", "]");
                for (var extension : family) {
                    var members = new StringJoiner(",", "[", "]");
                    for (Argument member : extension)
                        members.add(member.getName().substring(1));
                    result.add(members.toString());
                }
                System.out.println(id + " " + entry.getKey() + " " + elapsed
                                   + " " + used + " " + result);
            }
        }
        input.close();
    }
}
