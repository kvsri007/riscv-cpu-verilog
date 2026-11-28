module brent_kung_adder(
    input  [31:0] a,
    input  [31:0] b,
    input         cin,
    output reg [31:0] sum,
    output reg        cout
);

    reg [31:0] G [0:9];
    reg [31:0] P [0:9];

    reg [32:0] carry;

    integer i, s, d;

    always @(*) begin

        // Initial generate and propagate
        G[0] = a & b;
        P[0] = a ^ b;

        // Brent-Kung up-sweep
        for (s = 1; s <= 5; s = s + 1) begin

            d = 1 << (s-1);

            G[s] = G[s-1];
            P[s] = P[s-1];

            for (i = 0; i < 32; i = i + 1) begin
                if (((i+1) % (2*d)) == 0) begin
                    G[s][i] = G[s-1][i] |
                              (P[s-1][i] & G[s-1][i-d]);

                    P[s][i] = P[s-1][i] &
                              P[s-1][i-d];
                end
            end
        end

        // Brent-Kung down-sweep
        for (s = 6; s <= 9; s = s + 1) begin

            d = 1 << (9-s);

            G[s] = G[s-1];
            P[s] = P[s-1];

            for (i = 0; i < 32; i = i + 1) begin
                if ((((i+1) % (2*d)) == d) && (i >= d)) begin
                    G[s][i] = G[s-1][i] |
                              (P[s-1][i] & G[s-1][i-d]);

                    P[s][i] = P[s-1][i] &
                              P[s-1][i-d];
                end
            end
        end

        // Generate carries
        carry[0] = cin;

        for (i = 0; i < 32; i = i + 1) begin
            carry[i+1] = G[9][i] |
                         (P[9][i] & cin);
        end

        // Generate sum
        for (i = 0; i < 32; i = i + 1) begin
            sum[i] = P[0][i] ^ carry[i];
        end

        cout = carry[32];

    end

endmodule

