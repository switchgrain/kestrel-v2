# 0003 · Review before owner handoff

Requested on 2026-12-23. Bring the two sequential rounds used in C++ into the common agent instructions. The author simplifies and checks the implementation, then an independent reviewer inspects the resulting files read-only. Only the writer applies fixes. The reader receives evidence and an explicit list of open issues.

A single implementer checking their own work is cheaper, but a fresh review can spot shared assumptions and missing cases. If the reviewer cannot run, report that limitation without claiming independence. Neither round can grant owner acceptance. Revisit the amount of ceremony if the packet starts obscuring the code.
