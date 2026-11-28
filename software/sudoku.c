
#define GRID_ADDR 0x100u
#define DONE_ADDR 0x110u

#define GRID ((volatile unsigned char *)GRID_ADDR)
#define DONE (*(volatile unsigned char *)DONE_ADDR)

static inline __attribute__((always_inline))
int valid(int row, int col, int value)
{
    int i, r, c, index, cell;
    int box_row, box_col;

    box_row = (row >= 2) ? 2 : 0;
    box_col = (col >= 2) ? 2 : 0;

    // Check row and column
    for (i = 0; i < 4; i++)
    {
        if (i != col)
        {
            cell = GRID[row * 4 + i];
            if (cell > 9) cell -= 9;
            if (cell == value) return 0;
        }

        if (i != row)
        {
            cell = GRID[i * 4 + col];
            if (cell > 9) cell -= 9;
            if (cell == value) return 0;
        }
    }

    // Check 2x2 subgrid
    for (r = 0; r < 2; r++)
    {
        for (c = 0; c < 2; c++)
        {
            index = (box_row + r) * 4 + box_col + c;

            if (index != row * 4 + col)
            {
                cell = GRID[index];
                if (cell > 9) cell -= 9;
                if (cell == value) return 0;
            }
        }
    }

    return 1;
}

int main(void)
{
    int pos = 0;
    int row = 0;
    int col = 0;
    int candidate;

    while (pos < 16)
    {
        // Skip original clues
        if (GRID[pos] > 9)
        {
            pos++;
            col++;

            if (col == 4)
            {
                col = 0;
                row++;
            }

            continue;
        }

        candidate = GRID[pos] + 1;

        while (candidate <= 4 &&
               !valid(row, col, candidate))
        {
            candidate++;
        }

        if (candidate <= 4)
        {
            GRID[pos] = candidate;

            pos++;
            col++;

            if (col == 4)
            {
                col = 0;
                row++;
            }
        }
        else
        {
            GRID[pos] = 0;

            pos--;
            col--;

            if (col < 0)
            {
                col = 3;
                row--;
            }

            // Skip fixed clues while backtracking
            while (pos >= 0 && GRID[pos] > 9)
            {
                pos--;
                col--;

                if (col < 0)
                {
                    col = 3;
                    row--;
                }
            }

            if (pos < 0)
            {
                DONE = 0xEE;
                for (;;);
            }
        }
    }

    // Remove clue encoding
    for (pos = 0; pos < 16; pos++)
    {
        if (GRID[pos] > 9)
            GRID[pos] -= 9;
    }

    DONE = 0xA5;

    for (;;);
}
