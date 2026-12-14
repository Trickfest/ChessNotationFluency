# Interpreting the Arasan score

For Play & Record, keep **Live at 1 second** and **On Demand at 3 seconds**.
Both were useful at distinguishing which side is ahead. A longer search
occasionally changed the magnitude or improved a close call, but did not
consistently improve the score. The number is Arasan's estimate from White's
perspective, not a conversion to another engine's scale, material balance or
win probability. Use an explicit tablebase verdict when available. Otter
alone plays moves; this comparison does not test Otter's strength.

## Results on the fixed 500-position sample

The [measurements](EvaluationPositions.tsv) use 500 different games from the
[training catalog](CatalogCurationReport.md). Scores for **390** positions
are compared with an 8-second Stockfish search. The remaining **110** have
independent answers. This is a deliberately varied sample, not an estimate of
the frequency of errors in real games. Stockfish ran separately for this
study and is not part of the application.

| Check | Stockfish 250 ms | Arasan 1 s | Arasan 3 s |
| --- | ---: | ---: | ---: |
| Same leading side when the reference showed at least 0.50 | 246/246 | 246/246 | 246/246 |
| Opposite sign in the other 144 positions (zero is neutral) | 2 | 5 | 6 |
| Showed ≥1.00 either way when the reference showed <0.50 | 3 | 26 | 20 |
| Missed clear advantage (reference ≥3.00, returned <1.50 for that side) | 0/164 | 0/164 | 0/164 |
| Correct mating side **and** distance | 50/50 | 50/50 | 50/50 |

- **Near equality:** A 20-second reference recheck of all 36 close positions
  with a sign reversal or a reading of at least 1.00 still found 35 below
  0.50 in absolute value. None reached 1.00. Don't infer a forced win or
  draw from a small score. In the 48 positions with a reference advantage
  from 1.00 to just under 3.00, the median absolute score was 1.84 for the
  reference versus 4.19 and 4.17 for Arasan. The scales are different.
- **Decisive positions:** At a stricter matching threshold of 3.00, Stockfish
  250 ms fell below that threshold 10 times; neither Arasan mode did.
- **Known endgames:** Both Arasan modes matched all 60 independently probed
  outcomes (20 wins for each color and 20 draws, no missed draws). This
  exercises the same tablebase data through two different readers, not a
  claim about the accuracy of an unaided search. Neither Stockfish budget
  had tablebases; both estimated all 20 draws within 0.50 and favored the
  winning side by at least 0.50 in the other 40.
- **Tactical choices:** On 190 tactical, material-loss and sacrifice cases,
  the short Stockfish search and the two Arasan modes chose a different move
  from the reference 16, 35 and 32 times, respectively. Across the 44 affected
  positions, re-searching all 99 distinct continuations for 8 seconds each
  found **0, 1 and 2** differences costing the mover at least 1.50. All
  occurred in games 365 (ply 57) or 1276 (ply 43), where Black was already
  losing and remained so after both moves. This diagnostic compares search
  lines; CNF does not display or play the evaluator's suggestions.

## Repeating the comparison

Use the TSV as the fixture, not as exact numeric expectations. The catalog's
`games.pgnpack` SHA-256 is
`27ceeda1c75694c32f6545df69e111f210b7102c74f1522000090f5f49333604`.
Look up `game` by catalog game number and replay `ply` half-moves from the
start, keeping the history. Each game and position occurs once. No player
identities or personal games are included.

1. The sample was selected before scoring. Rank candidates within each group
   by SHA-256 of `cnf-C:<game>:<ply>`, excluding previously selected games
   and positions. It includes 60 quiet openings, 70 quiet middlegames,
   70 check/capture sequences, 60 sustained material losses, 60 temporary
   sacrifices or mating attacks, 70 quiet endgames, 14 mates in one, 36 mates
   in two and 60 tablebase cases. The group labels describe the played
   continuation; they are not assertions that it was best.
2. Independently verify the 14 immediate mates and enumerate all legal
   defenses for the 36 forced two-move mates, excluding shorter mates.
   Use a separate Syzygy reader (here python-chess, `chess` 1.11.2) on the
   [bundled tables](../BundledContent/README.md#play--record-endgames).
   There are 12 three-piece, 18 four-piece and 30 five-piece positions with
   the half-move clock reset. Count cursed wins and blessed losses as draws.
3. Run the [pinned Arasan package](PlayAndRecordArchitecture.md#build-and-platform-boundaries)
   and a separate StockfishEmbedded reference (revision
   `9c4d12b225f3f9e0a96ad873841bb195d08ec83e`, `nn-6abd563d6cfa.nnue`).
   Use arm64 Release builds, one thread per engine, 16 MiB hash, one line,
   no book, full strength, and reset with `ucinewgame` and `isready`
   before each search. Set the position anew. Arasan uses Syzygy probe
   depth 4 and the 50-move rule; read its explicit root result for covered
   cases. Otherwise use `go movetime` and the last unbounded main-line score
   through `bestmove`. Rotate the four time budgets to reduce order effects.
   The original run used six independent pairs of processes on one Mac.
   Search times, load and engine versions affect the results.

In the TSV, `SF` and `A` identify the engine; numbers in the header are
milliseconds. All scores are **White-relative**: signed centipawns,
`M<n>` for signed moves to mate, or `W/D/B` for White win/draw/Black win.
A dash means not applicable or not measured. `truth` is populated only for
proven cases. `move` gives the UCI move; `after` gives the separate 8-second
Stockfish score after that move. To compare continuations, cap both scores
at ±10.00 (including mates), subtract the candidate's score from the
reference move's score, and reverse the sign for Black to move. Count only
losses of at least 1.50. This threshold focuses on substantial changes,
not a few centipawns or alternative moves in a won game.
