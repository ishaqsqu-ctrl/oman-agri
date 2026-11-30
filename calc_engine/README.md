# calc_engine

The calculation engine of the Oman farming app (SPEC §6–8, §13; CLAUDE.md rule 1).
Pure Dart: no Flutter, no network, no AI. The app and the advisor call it; neither
computes a quantity itself.

Run the tests:

    dart test

Each formula gets tests from worked examples (FAO-56 and the SPEC) before it is used.
