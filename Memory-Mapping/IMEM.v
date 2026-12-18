/*
    Instruction Memory

    Referencias:
    https://instructionsets.com/risc-v/
    https://pages.hmc.edu/harris/class/e85/000_RISCV_summary.pdf
*/

module IMEM (
    input i_Clk,
    input i_Rst,
    input [31:0] i_Address,
    input i_oe,
    output reg [31:0] o_Instruction
);

    always @(posedge i_Clk) begin

        if (i_Rst) begin
            o_Instruction <= 32'h00000013; // NOP
        end 
        
        else if (i_oe) begin
            case (i_Address)
                
                32'h00400000: o_Instruction <= 32'h123452B7;  // lui    x5, 0x12345
                32'h00400004: o_Instruction <= 32'h12345337;  // lui    x6, 0x12345
                32'h00400008: o_Instruction <= 32'h3E629463;  // bne    x5, x6, +0x3E8
                32'h0040000C: o_Instruction <= 32'h00001297;  // auipc  x5, 0x1
                32'h00400010: o_Instruction <= 32'h3E028063;  // beq    x5, x0, +0x3E0
                32'h00400014: o_Instruction <= 32'h00A00293;  // addi   x5, x0, 10
                32'h00400018: o_Instruction <= 32'hFFD28313;  // addi   x6, x5, -3
                32'h0040001C: o_Instruction <= 32'h00700393;  // addi   x7, x0, 7
                32'h00400020: o_Instruction <= 32'h3C731863;  // bne    x6, x7, +0x3D0
                32'h00400024: o_Instruction <= 32'h006283B3;  // add    x7, x5, x6
                32'h00400028: o_Instruction <= 32'h01100E13;  // addi   x28, x0, 17
                32'h0040002C: o_Instruction <= 32'h3DC39263;  // bne    x7, x28, +0x3C4
                32'h00400030: o_Instruction <= 32'h405E03B3;  // sub    x7, x28, x5
                32'h00400034: o_Instruction <= 32'h3A639E63;  // bne    x7, x6, +0x3BC
                32'h00400038: o_Instruction <= 32'h0FF00293;  // addi   x5, x0, 255
                32'h0040003C: o_Instruction <= 32'h0F02C313;  // xori   x6, x5, 240
                32'h00400040: o_Instruction <= 32'h00F00393;  // addi   x7, x0, 15
                32'h00400044: o_Instruction <= 32'h3A731663;  // bne    x6, x7, +0x3AC
                32'h00400048: o_Instruction <= 32'h7002E313;  // ori    x6, x5, 1792
                32'h0040004C: o_Instruction <= 32'h7FF00393;  // addi   x7, x0, 2047
                32'h00400050: o_Instruction <= 32'h3A731063;  // bne    x6, x7, +0x3A0
                32'h00400054: o_Instruction <= 32'h0F02F313;  // andi   x6, x5, 240
                32'h00400058: o_Instruction <= 32'h0F000393;  // addi   x7, x0, 240
                32'h0040005C: o_Instruction <= 32'h38731A63;  // bne    x6, x7, +0x394
                32'h00400060: o_Instruction <= 32'h0AA00293;  // addi   x5, x0, 170
                32'h00400064: o_Instruction <= 32'h05500313;  // addi   x6, x0, 85
                32'h00400068: o_Instruction <= 32'h0062C3B3;  // xor    x7, x5, x6
                32'h0040006C: o_Instruction <= 32'h0FF00E13;  // addi   x28, x0, 255
                32'h00400070: o_Instruction <= 32'h39C39063;  // bne    x7, x28, +0x380
                32'h00400074: o_Instruction <= 32'h0062E3B3;  // or     x7, x5, x6
                32'h00400078: o_Instruction <= 32'h37C39C63;  // bne    x7, x28, +0x378
                32'h0040007C: o_Instruction <= 32'h0062F3B3;  // and    x7, x5, x6
                32'h00400080: o_Instruction <= 32'h36039863;  // bne    x7, x0, +0x370
                32'h00400084: o_Instruction <= 32'h00100293;  // addi   x5, x0, 1
                32'h00400088: o_Instruction <= 32'h00429313;  // slli   x6, x5, 4
                32'h0040008C: o_Instruction <= 32'h01000393;  // addi   x7, x0, 16
                32'h00400090: o_Instruction <= 32'h36731063;  // bne    x6, x7, +0x360
                32'h00400094: o_Instruction <= 32'h0023D313;  // srli   x6, x7, 2
                32'h00400098: o_Instruction <= 32'h00400E13;  // addi   x28, x0, 4
                32'h0040009C: o_Instruction <= 32'h35C31A63;  // bne    x6, x28, +0x354
                32'h004000A0: o_Instruction <= 32'hFF000293;  // addi   x5, x0, -16
                32'h004000A4: o_Instruction <= 32'h4022D313;  // srai   x6, x5, 2
                32'h004000A8: o_Instruction <= 32'hFFC00393;  // addi   x7, x0, -4
                32'h004000AC: o_Instruction <= 32'h34731263;  // bne    x6, x7, +0x344
                32'h004000B0: o_Instruction <= 32'h00100293;  // addi   x5, x0, 1
                32'h004000B4: o_Instruction <= 32'h00400313;  // addi   x6, x0, 4
                32'h004000B8: o_Instruction <= 32'h006293B3;  // sll    x7, x5, x6
                32'h004000BC: o_Instruction <= 32'h01000E13;  // addi   x28, x0, 16
                32'h004000C0: o_Instruction <= 32'h33C39863;  // bne    x7, x28, +0x330
                32'h004000C4: o_Instruction <= 32'h00200313;  // addi   x6, x0, 2
                32'h004000C8: o_Instruction <= 32'h006E53B3;  // srl    x7, x28, x6
                32'h004000CC: o_Instruction <= 32'h00400E93;  // addi   x29, x0, 4
                32'h004000D0: o_Instruction <= 32'h33D39063;  // bne    x7, x29, +0x320
                32'h004000D4: o_Instruction <= 32'hFF000293;  // addi   x5, x0, -16
                32'h004000D8: o_Instruction <= 32'h4062D3B3;  // sra    x7, x5, x6
                32'h004000DC: o_Instruction <= 32'hFFC00E93;  // addi   x29, x0, -4
                32'h004000E0: o_Instruction <= 32'h31D39863;  // bne    x7, x29, +0x310
                32'h004000E4: o_Instruction <= 32'h00A00293;  // addi   x5, x0, 10
                32'h004000E8: o_Instruction <= 32'h0142A313;  // slti   x6, x5, 20
                32'h004000EC: o_Instruction <= 32'h00100393;  // addi   x7, x0, 1
                32'h004000F0: o_Instruction <= 32'h30731063;  // bne    x6, x7, +0x300
                32'h004000F4: o_Instruction <= 32'hFF600293;  // addi   x5, x0, -10
                32'h004000F8: o_Instruction <= 32'h0142B313;  // sltiu  x6, x5, 20
                32'h004000FC: o_Instruction <= 32'h2E031A63;  // bne    x6, x0, +0x2F4
                32'h00400100: o_Instruction <= 32'h00A00293;  // addi   x5, x0, 10
                32'h00400104: o_Instruction <= 32'h01400313;  // addi   x6, x0, 20
                32'h00400108: o_Instruction <= 32'h0062A3B3;  // slt    x7, x5, x6
                32'h0040010C: o_Instruction <= 32'h00100E13;  // addi   x28, x0, 1
                32'h00400110: o_Instruction <= 32'h2FC39063;  // bne    x7, x28, +0x2E0
                32'h00400114: o_Instruction <= 32'h005333B3;  // sltu   x7, x6, x5
                32'h00400118: o_Instruction <= 32'h2C039C63;  // bne    x7, x0, +0x2D8
                32'h0040011C: o_Instruction <= 32'h0FC10417;  // auipc  x8, 0x0FC10
                32'h00400120: o_Instruction <= 32'hEE440413;  // addi   x8, x8, -284
                32'h00400124: o_Instruction <= 32'h12345337;  // lui    x6, 0x12345
                32'h00400128: o_Instruction <= 32'h67830313;  // addi   x6, x6, 1656
                32'h0040012C: o_Instruction <= 32'h00642023;  // sw     x6, 0(x8)
                32'h00400130: o_Instruction <= 32'h0000B3B7;  // lui    x7, 0xB
                32'h00400134: o_Instruction <= 32'hABB38393;  // addi   x7, x7, -1349
                32'h00400138: o_Instruction <= 32'h00741223;  // sh     x7, 4(x8)
                32'h0040013C: o_Instruction <= 32'h0CC00E13;  // addi   x28, x0, 204
                32'h00400140: o_Instruction <= 32'h01C40423;  // sb     x28, 8(x8)
                32'h00400144: o_Instruction <= 32'h00042E83;  // lw     x29, 0(x8)
                32'h00400148: o_Instruction <= 32'h2A6E9463;  // bne    x29, x6, +0x2A8
                32'h0040014C: o_Instruction <= 32'h00441F03;  // lh     x30, 4(x8)
                32'h00400150: o_Instruction <= 32'hFFFFBFB7;  // lui    x31, 0xFFFFB
                32'h00400154: o_Instruction <= 32'hABBF8F93;  // addi   x31, x31, -1349
                32'h00400158: o_Instruction <= 32'h29FF1C63;  // bne    x30, x31, +0x298
                32'h0040015C: o_Instruction <= 32'h00445F03;  // lhu    x30, 4(x8)
                32'h00400160: o_Instruction <= 32'h0000BFB7;  // lui    x31, 0xB
                32'h00400164: o_Instruction <= 32'hABBF8F93;  // addi   x31, x31, -1349
                32'h00400168: o_Instruction <= 32'h29FF1463;  // bne    x30, x31, +0x288
                32'h0040016C: o_Instruction <= 32'h00840F03;  // lb     x30, 8(x8)
                32'h00400170: o_Instruction <= 32'hFCC00F93;  // addi   x31, x0, -52
                32'h00400174: o_Instruction <= 32'h27FF1E63;  // bne    x30, x31, +0x27C
                32'h00400178: o_Instruction <= 32'h00844F03;  // lbu    x30, 8(x8)
                32'h0040017C: o_Instruction <= 32'h0CC00F93;  // addi   x31, x0, 204
                32'h00400180: o_Instruction <= 32'h27FF1863;  // bne    x30, x31, +0x270
                32'h00400184: o_Instruction <= 32'h00500293;  // addi   x5, x0, 5
                32'h00400188: o_Instruction <= 32'h00A00313;  // addi   x6, x0, 10
                32'h0040018C: o_Instruction <= 32'h00500393;  // addi   x7, x0, 5
                32'h00400190: o_Instruction <= 32'hFF600E13;  // addi   x28, x0, -10
                32'h00400194: o_Instruction <= 32'hFF600E93;  // addi   x29, x0, -10
                32'h00400198: o_Instruction <= 32'h00728463;  // beq    x5, x7, +0x8
                32'h0040019C: o_Instruction <= 32'h2540006F;  // jal    x0, +0x254
                32'h004001A0: o_Instruction <= 32'h01DE0463;  // beq    x28, x29, +0x8
                32'h004001A4: o_Instruction <= 32'h24C0006F;  // jal    x0, +0x24C
                32'h004001A8: o_Instruction <= 32'h00629463;  // bne    x5, x6, +0x8
                32'h004001AC: o_Instruction <= 32'h2440006F;  // jal    x0, +0x244
                32'h004001B0: o_Instruction <= 32'h01C29463;  // bne    x5, x28, +0x8
                32'h004001B4: o_Instruction <= 32'h23C0006F;  // jal    x0, +0x23C
                32'h004001B8: o_Instruction <= 32'h0062C463;  // blt    x5, x6, +0x8
                32'h004001BC: o_Instruction <= 32'h2340006F;  // jal    x0, +0x234
                32'h004001C0: o_Instruction <= 32'h005E4463;  // blt    x28, x5, +0x8
                32'h004001C4: o_Instruction <= 32'h22C0006F;  // jal    x0, +0x22C
                32'h004001C8: o_Instruction <= 32'h00535463;  // bge    x6, x5, +0x8
                32'h004001CC: o_Instruction <= 32'h2240006F;  // jal    x0, +0x224
                32'h004001D0: o_Instruction <= 32'h01C2D463;  // bge    x5, x28, +0x8
                32'h004001D4: o_Instruction <= 32'h21C0006F;  // jal    x0, +0x21C
                32'h004001D8: o_Instruction <= 32'h0062E463;  // bltu   x5, x6, +0x8
                32'h004001DC: o_Instruction <= 32'h2140006F;  // jal    x0, +0x214
                32'h004001E0: o_Instruction <= 32'h01C2E463;  // bltu   x5, x28, +0x8
                32'h004001E4: o_Instruction <= 32'h20C0006F;  // jal    x0, +0x20C
                32'h004001E8: o_Instruction <= 32'h00537463;  // bgeu   x6, x5, +0x8
                32'h004001EC: o_Instruction <= 32'h2040006F;  // jal    x0, +0x204
                32'h004001F0: o_Instruction <= 32'h005E7463;  // bgeu   x28, x5, +0x8
                32'h004001F4: o_Instruction <= 32'h1FC0006F;  // jal    x0, +0x1FC
                32'h004001F8: o_Instruction <= 32'h00800F6F;  // jal    x30, +0x8
                32'h004001FC: o_Instruction <= 32'h1F40006F;  // jal    x0, +0x1F4
                32'h00400200: o_Instruction <= 32'h00000F97;  // auipc  x31, 0x0
                32'h00400204: o_Instruction <= 32'h010F8F93;  // addi   x31, x31, 16
                32'h00400208: o_Instruction <= 32'h000F8067;  // jalr   x0, 0(x31)
                32'h0040020C: o_Instruction <= 32'h1E40006F;  // jal    x0, +0x1E4
                32'h00400210: o_Instruction <= 32'h00100013;  // addi   x0, x0, 1
                32'h00400214: o_Instruction <= 32'h1C001E63;  // bne    x0, x0, +0x1DC
                32'h00400218: o_Instruction <= 32'hDEADC2B7;  // lui    x5, 0xDEADC
                32'h0040021C: o_Instruction <= 32'hEEF28293;  // addi   x5, x5, -273
                32'h00400220: o_Instruction <= 32'h00028313;  // addi   x6, x5, 0
                32'h00400224: o_Instruction <= 32'h00030393;  // addi   x7, x6, 0
                32'h00400228: o_Instruction <= 32'h00038F93;  // addi   x31, x7, 0
                32'h0040022C: o_Instruction <= 32'hDEADC2B7;  // lui    x5, 0xDEADC
                32'h00400230: o_Instruction <= 32'hEEF28293;  // addi   x5, x5, -273
                32'h00400234: o_Instruction <= 32'h1A5F9E63;  // bne    x31, x5, +0x1BC
                32'h00400238: o_Instruction <= 32'h000185B7;  // lui    x11, 0x18
                32'h0040023C: o_Instruction <= 32'h6A058593;  // addi   x11, x11, 1696
                32'h00400240: o_Instruction <= 32'h00200613;  // addi   x12, x0, 2
                32'h00400244: o_Instruction <= 32'hEE6B36B7;  // lui    x13, 0xEE6B3
                32'h00400248: o_Instruction <= 32'h80068693;  // addi   x13, x13, -2048
                32'h0040024C: o_Instruction <= 32'h000312B7;  // lui    x5, 0x31
                32'h00400250: o_Instruction <= 32'hD4028293;  // addi   x5, x5, -704
                32'h00400254: o_Instruction <= 32'hDCD65337;  // lui    x6, 0xDCD65
                32'h00400258: o_Instruction <= 32'hFFF00393;  // addi   x7, x0, -1
                32'h0040025C: o_Instruction <= 32'h00100E13;  // addi   x28, x0, 1
                32'h00400260: o_Instruction <= 32'h02C58533;  // mul    x10, x11, x12
                32'h00400264: o_Instruction <= 32'h18551663;  // bne    x10, x5, +0x18C
                32'h00400268: o_Instruction <= 32'h02C68533;  // mul    x10, x13, x12
                32'h0040026C: o_Instruction <= 32'h18651263;  // bne    x10, x6, +0x184
                32'h00400270: o_Instruction <= 32'h02C59533;  // mulh   x10, x11, x12
                32'h00400274: o_Instruction <= 32'h16051E63;  // bne    x10, x0, +0x17C
                32'h00400278: o_Instruction <= 32'h02C69533;  // mulh   x10, x13, x12
                32'h0040027C: o_Instruction <= 32'h16751A63;  // bne    x10, x7, +0x174
                32'h00400280: o_Instruction <= 32'h02C6B533;  // mulhu  x10, x13, x12
                32'h00400284: o_Instruction <= 32'h17C51663;  // bne    x10, x28, +0x16C
                32'h00400288: o_Instruction <= 32'h02C6A533;  // mulhsu x10, x13, x12
                32'h0040028C: o_Instruction <= 32'h16751263;  // bne    x10, x7, +0x164
                32'h00400290: o_Instruction <= 32'h02D62533;  // mulhsu x10, x12, x13
                32'h00400294: o_Instruction <= 32'h15C51E63;  // bne    x10, x28, +0x15C
                32'h00400298: o_Instruction <= 32'h000028B7;  // lui    x17, 0x2
                32'h0040029C: o_Instruction <= 32'hE8288893;  // addi   x17, x17, -382
                32'h004002A0: o_Instruction <= 32'h00010437;  // lui    x8, 0x10
                32'h004002A4: o_Instruction <= 32'hFFF40413;  // addi   x8, x8, -1
                32'h004002A8: o_Instruction <= 32'h01200493;  // addi   x9, x0, 18
                32'h004002AC: o_Instruction <= 32'h03400913;  // addi   x18, x0, 52
                32'h004002B0: o_Instruction <= 32'h05600993;  // addi   x19, x0, 86
                32'h004002B4: o_Instruction <= 32'h07800A13;  // addi   x20, x0, 120
                32'h004002B8: o_Instruction <= 32'h09000A93;  // addi   x21, x0, 144
                32'h004002BC: o_Instruction <= 32'h0AB00B13;  // addi   x22, x0, 171
                32'h004002C0: o_Instruction <= 32'h0CD00B93;  // addi   x23, x0, 205
                32'h004002C4: o_Instruction <= 32'h0EF00C13;  // addi   x24, x0, 239
                32'h004002C8: o_Instruction <= 32'h80848433;  // crcb   x8, x9, x8
                32'h004002CC: o_Instruction <= 32'h80890433;  // crcb   x8, x18, x8
                32'h004002D0: o_Instruction <= 32'h80898433;  // crcb   x8, x19, x8
                32'h004002D4: o_Instruction <= 32'h808A0433;  // crcb   x8, x20, x8
                32'h004002D8: o_Instruction <= 32'h808A8433;  // crcb   x8, x21, x8
                32'h004002DC: o_Instruction <= 32'h808B0433;  // crcb   x8, x22, x8
                32'h004002E0: o_Instruction <= 32'h808B8433;  // crcb   x8, x23, x8
                32'h004002E4: o_Instruction <= 32'h808C0433;  // crcb   x8, x24, x8
                32'h004002E8: o_Instruction <= 32'h11141463;  // bne    x8, x17, +0x108
                32'h004002EC: o_Instruction <= 32'h000102B7;  // lui    x5, 0x10
                32'h004002F0: o_Instruction <= 32'hFFF28293;  // addi   x5, x5, -1
                32'h004002F4: o_Instruction <= 32'h00001337;  // lui    x6, 0x1
                32'h004002F8: o_Instruction <= 32'h23430313;  // addi   x6, x6, 564
                32'h004002FC: o_Instruction <= 32'h000053B7;  // lui    x7, 0x5
                32'h00400300: o_Instruction <= 32'h67838393;  // addi   x7, x7, 1656
                32'h00400304: o_Instruction <= 32'h00009E37;  // lui    x28, 0x9
                32'h00400308: o_Instruction <= 32'h0ABE0E13;  // addi   x28, x28, 171
                32'h0040030C: o_Instruction <= 32'h0000DEB7;  // lui    x29, 0xD
                32'h00400310: o_Instruction <= 32'hDEFE8E93;  // addi   x29, x29, -529
                32'h00400314: o_Instruction <= 32'h805312B3;  // crch   x5, x6, x5
                32'h00400318: o_Instruction <= 32'h805392B3;  // crch   x5, x7, x5
                32'h0040031C: o_Instruction <= 32'h805E12B3;  // crch   x5, x28, x5
                32'h00400320: o_Instruction <= 32'h805E92B3;  // crch   x5, x29, x5
                32'h00400324: o_Instruction <= 32'h0D129663;  // bne    x5, x17, +0x0CC
                32'h00400328: o_Instruction <= 32'h00010537;  // lui    x10, 0x10
                32'h0040032C: o_Instruction <= 32'hFFF50513;  // addi   x10, x10, -1
                32'h00400330: o_Instruction <= 32'h123455B7;  // lui    x11, 0x12345
                32'h00400334: o_Instruction <= 32'h67858593;  // addi   x11, x11, 1656
                32'h00400338: o_Instruction <= 32'h90ABD637;  // lui    x12, 0x90ABD
                32'h0040033C: o_Instruction <= 32'hDEF60613;  // addi   x12, x12, -529
                32'h00400340: o_Instruction <= 32'h80A5A533;  // crcw   x10, x11, x10
                32'h00400344: o_Instruction <= 32'h80A62533;  // crcw   x10, x12, x10
                32'h00400348: o_Instruction <= 32'h0B151463;  // bne    x10, x17, +0x0A8
                32'h0040034C: o_Instruction <= 32'h00000297;  // auipc  x5, 0x0
                32'h00400350: o_Instruction <= 32'h0AC28293;  // addi   x5, x5, 172
                32'h00400354: o_Instruction <= 32'h0002A303;  // lw     x6, 0(x5)
                32'h00400358: o_Instruction <= 32'h0042A383;  // lw     x7, 4(x5)
                32'h0040035C: o_Instruction <= 32'h00010537;  // lui    x10, 0x10
                32'h00400360: o_Instruction <= 32'hFFF50513;  // addi   x10, x10, -1
                32'h00400364: o_Instruction <= 32'h80A32533;  // crcw   x10, x6, x10
                32'h00400368: o_Instruction <= 32'h80A3A533;  // crcw   x10, x7, x10
                32'h0040036C: o_Instruction <= 32'h000028B7;  // lui    x17, 0x2
                32'h00400370: o_Instruction <= 32'hE8288893;  // addi   x17, x17, -382
                32'h00400374: o_Instruction <= 32'h07151E63;  // bne    x10, x17, +0x07C
                32'h00400378: o_Instruction <= 32'h01400293;  // addi   x5, x0, 20
                32'h0040037C: o_Instruction <= 32'h00A00313;  // addi   x6, x0, 10
                32'h00400380: o_Instruction <= 32'h006283B3;  // add    x7, x5, x6
                32'h00400384: o_Instruction <= 32'h40628E33;  // sub    x28, x5, x6
                32'h00400388: o_Instruction <= 32'h03C38EB3;  // mul    x29, x7, x28
                32'h0040038C: o_Instruction <= 32'h12C00F13;  // addi   x30, x0, 300
                32'h00400390: o_Instruction <= 32'h07EE9063;  // bne    x29, x30, +0x060
                32'h00400394: o_Instruction <= 32'h00000297;  // auipc  x5, 0x0
                32'h00400398: o_Instruction <= 32'h06C28293;  // addi   x5, x5, 108
                32'h0040039C: o_Instruction <= 32'h0FC10317;  // auipc  x6, 0x0FC10
                32'h004003A0: o_Instruction <= 32'hC7430313;  // addi   x6, x6, -908
                32'h004003A4: o_Instruction <= 32'h00300393;  // addi   x7, x0, 3
                32'h004003A8: o_Instruction <= 32'h0002AE03;  // lw     x28, 0(x5)
                32'h004003AC: o_Instruction <= 32'h01C32023;  // sw     x28, 0(x6)
                32'h004003B0: o_Instruction <= 32'h00428293;  // addi   x5, x5, 4
                32'h004003B4: o_Instruction <= 32'h00430313;  // addi   x6, x6, 4
                32'h004003B8: o_Instruction <= 32'hFFF38393;  // addi   x7, x7, -1
                32'h004003BC: o_Instruction <= 32'hFE0396E3;  // bne    x7, x0, -0x14
                32'h004003C0: o_Instruction <= 32'h0FC10317;  // auipc  x6, 0x0FC10
                32'h004003C4: o_Instruction <= 32'hC5030313;  // addi   x6, x6, -944
                32'h004003C8: o_Instruction <= 32'h00032E03;  // lw     x28, 0(x6)
                32'h004003CC: o_Instruction <= 32'h11111EB7;  // lui    x29, 0x11111
                32'h004003D0: o_Instruction <= 32'h111E8E93;  // addi   x29, x29, 273
                32'h004003D4: o_Instruction <= 32'h01DE1E63;  // bne    x28, x29, +0x01C
                32'h004003D8: o_Instruction <= 32'h00832E03;  // lw     x28, 8(x6)
                32'h004003DC: o_Instruction <= 32'h33333EB7;  // lui    x29, 0x33333
                32'h004003E0: o_Instruction <= 32'h333E8E93;  // addi   x29, x29, 819
                32'h004003E4: o_Instruction <= 32'h01DE1663;  // bne    x28, x29, +0x00C
                32'h004003E8: o_Instruction <= 32'h00000213;  // addi   x4, x0, 0
                32'h004003EC: o_Instruction <= 32'h0000006F;  // jal    x0, 0
                32'h004003F0: o_Instruction <= 32'hFFF00213;  // addi   x4, x0, -1
                32'h004003F4: o_Instruction <= 32'h0000006F;  // jal    x0, 0
                32'h004003F8: o_Instruction <= 32'h12345678;  // .word  0x12345678
                32'h004003FC: o_Instruction <= 32'h90ABCDEF;  // .word  0x90ABCDEF
                32'h00400400: o_Instruction <= 32'h11111111;  // .word  0x11111111
                32'h00400404: o_Instruction <= 32'h22222222;  // .word  0x22222222
                32'h00400408: o_Instruction <= 32'h33333333;  // .word  0x33333333

                default: o_Instruction <= 32'h00000013; // NOP
            endcase
        end
    end  
endmodule