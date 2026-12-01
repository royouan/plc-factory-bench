PROGRAM Reflow
VAR ... END_VAR

// Constants
...
// Remove exited board if X1 false
IF NOT X1 THEN ... remove board at exit ... END_IF;

// Update positions
FOR i := 1 TO board_count DO
   IF X1 AND board_x[i] >= EXIT_X - 1.0 THEN
      board_x[i] := EXIT_X;
   ELSE
      // if X1 true and not exit, clamp to safe exit? maybe not move beyond SAFE_EXIT_X
      IF X1 AND board_x[i] >= SAFE_EXIT_X THEN
         board_x[i] := SAFE_EXIT_X;
      ELSE
         board_x[i] := board_x[i] + D51 / 6000.0;
         IF board_x[i] >= EXIT_X AND NOT X1 THEN
            board_x[i] := EXIT_X; // optional clamp even if X1 not yet
         END_IF;
      END_IF;
   END_IF;
END_FOR;
