// Zigor16x design
//
// Key components:
// - registers: 8 general-purpose 16-bit registers (R0 to R7)
// - program counter: 16-bit, points to the next instruction to execute
// - stack pointer: 16-bit, initializes at the top of memory (0xFFFF), stack grows downward
// - memory: 64kb (65536 bytes) byte-addressable memory, with 16-bit words stored in little-endian format
//    (least significant byte at lower address)
//
// Instruction format:
// - instruction are 16-bit wide
// - opcode: currently 4 bits (msb, instr >> 12 & 0xF), with plans to expand
// - params: vary by instruction, including register indices (3 bits each) and immediates
// - memory access for instructions is little-endian: low byte first, high byte second
//
// supported instructions:
// - NOP: no operation
// - ADD Rd, Rs, Rt: Rd = Rs + Rt
// - SUB Rd, Rs, Rt: Rd = Rs - Rt
// - MOV Rd, Rs: Rd = Rs
// - LDI Rd, imm9: load 9-bit immediate into Rd
// - LD Rd, [Rs]: load 16-bit from memory address in Rs into Rd
// - ST [Rs], Rd: store 16-bit from Rd to memory address in Rs
// - PUSH Rd: push Rd onto stack
// - POP Rd: pop from stack Rd
// - JMP imm12: jmp to 12-bit imediate address
//
// Execution:
// - the cpu executes instructions sequentially via the step() method
// - each step fetches a 16-bit instruction, increments PC by 2, decodes the opcode, and calls the handler
//
// TODO: expand opcode space to 8 bits for more instructions
// TODO: add flags register (e.g., zero, carry, overflow) and update arithmetic instructions accordingly
// TODO: implement conditional branching instructions (e.g., BEQ, BNE)
// TODO: add interrupt handling and io ports
// TODO: implement memory protection or segmentation
// TODO: optimize performance for larger programs
// TODO: add debugging features like breakpoints and register dumping

const std = @import("std");

const CPU = struct {
	registers: [8]u16,	// R0 to R7
	pc: u16,			// program counter
	sp: u16,			// stack pointer
	memory: [65536]u8,  // 64kb memory
	
	pub fn init() CPU {
		return .{
			.registers = [_]u16{0} ** 8,
			.pc = 0,
			.sp = 0xFFFF, // start at top of memory
			.memory = [_]u8{0} ** 65536,
		};
	}

	pub fn step(self: *CPU) void {
		const instr = self.readU16(self.pc);
		self.pc += 2;

		const opcode = (instr >> 12) & 0xF;
		handlers[opcode](self, instr);
	}

	fn readU16(self: *CPU, addr: u16) u16 {
		return (@as(u16, self.memory[addr + 1]) << 8) | self.memory[addr];
	}
	fn writeU16(self: *CPU, addr: u16, val: u16) void {
		self.memory[addr] = @truncate(val);
		self.memory[addr + 1] = @truncate(val >> 8);
	}
};

const InstructionHandler = *const fn(*CPU, u16) void;

fn nop(_: *CPU, _: u16) void {}

fn add(self: *CPU, instr: u16) void {
	const rd = (instr >> 9) & 0x7;
	const rs = (instr >> 6) & 0x7;
	const rt = (instr >> 3) & 0x7;
	self.registers[rd] = self.registers[rs] + self.registers[rt];
}

fn sub(self: *CPU, instr: u16) void {
	const rd = (instr >> 9) & 0x7;
	const rs = (instr >> 6) & 0x7;
	const rt = (instr >> 3) & 0x7;
	self.registers[rd] = self.registers[rs] - self.registers[rt];
}

fn mov(self: *CPU, instr: u16) void {
	const rd = (instr >> 9) & 0x7;
	const rs = (instr >> 6) & 0x7;
	self.registers[rd] = self.registers[rs];
}

fn ldi(self: *CPU, instr: u16) void {
	const rd = (instr >> 9) & 0x7;
	const imm = instr & 0x1FF;
	self.registers[rd] = imm;
}

fn ld(self: *CPU, instr: u16) void {
	const rd = (instr >> 9) & 0x7;
	const rs = (instr >> 6) & 0x7;
	const addr = self.registers[rs];
	self.registers[rd] = self.readU16(addr);
}

fn st(self: *CPU, instr: u16) void {
	const rd = (instr >> 9) & 0x7;
	const rs = (instr >> 6) & 0x7;
	const addr = self.registers[rs];
	self.writeU16(addr, self.registers[rd]);
}

fn push(self: *CPU, instr: u16) void {
	const rd = (instr >> 9) & 0x7;
	self.sp -= 2;
	self.writeU16(self.sp, self.registers[rd]);
}

fn pop(self: *CPU, instr: u16) void {
	const rd = (instr >> 9) & 0x7;
	self.registers[rd] = self.readU16(self.sp);
	self.sp += 2;
}

fn jmp(self: *CPU, instr: u16) void {
	const imm = instr & 0xFFF;
	self.pc = imm;
}

fn undefinedHandler(_: *CPU, instr: u16) void {
	std.debug.print("undefined opcode: {x}\n", .{instr >> 12});
}

const handlers: [256]InstructionHandler = .{
    &nop, &add, &sub, &mov, &ldi, &ld, &st, &push, 
    &pop, &jmp, &undefinedHandler, &undefinedHandler, &undefinedHandler, &undefinedHandler, &undefinedHandler, &undefinedHandler,
    &undefinedHandler, &undefinedHandler, &undefinedHandler, &undefinedHandler, &undefinedHandler, &undefinedHandler, &undefinedHandler, &undefinedHandler,
    &undefinedHandler, &undefinedHandler, &undefinedHandler, &undefinedHandler, &undefinedHandler, &undefinedHandler, &undefinedHandler, &undefinedHandler,
    &undefinedHandler, &undefinedHandler, &undefinedHandler, &undefinedHandler,
    &undefinedHandler, &undefinedHandler, &undefinedHandler, &undefinedHandler,
    &undefinedHandler, &undefinedHandler, &undefinedHandler, &undefinedHandler,
    &undefinedHandler, &undefinedHandler, &undefinedHandler, &undefinedHandler,
    &undefinedHandler, &undefinedHandler, &undefinedHandler, &undefinedHandler,
    &undefinedHandler, &undefinedHandler, &undefinedHandler, &undefinedHandler,
    &undefinedHandler, &undefinedHandler, &undefinedHandler, &undefinedHandler,
    &undefinedHandler, &undefinedHandler, &undefinedHandler, &undefinedHandler,
    &undefinedHandler, &undefinedHandler, &undefinedHandler, &undefinedHandler,
    &undefinedHandler, &undefinedHandler, &undefinedHandler, &undefinedHandler,
    &undefinedHandler, &undefinedHandler, &undefinedHandler, &undefinedHandler,
    &undefinedHandler, &undefinedHandler, &undefinedHandler, &undefinedHandler,
    &undefinedHandler, &undefinedHandler, &undefinedHandler, &undefinedHandler,
    &undefinedHandler, &undefinedHandler, &undefinedHandler, &undefinedHandler,
    &undefinedHandler, &undefinedHandler, &undefinedHandler, &undefinedHandler,
    &undefinedHandler, &undefinedHandler, &undefinedHandler, &undefinedHandler,
    &undefinedHandler, &undefinedHandler, &undefinedHandler, &undefinedHandler,
    &undefinedHandler, &undefinedHandler, &undefinedHandler, &undefinedHandler,
    &undefinedHandler, &undefinedHandler, &undefinedHandler, &undefinedHandler,
    &undefinedHandler, &undefinedHandler, &undefinedHandler, &undefinedHandler,
    &undefinedHandler, &undefinedHandler, &undefinedHandler, &undefinedHandler,
    &undefinedHandler, &undefinedHandler, &undefinedHandler, &undefinedHandler,
    &undefinedHandler, &undefinedHandler, &undefinedHandler, &undefinedHandler,
    &undefinedHandler, &undefinedHandler, &undefinedHandler, &undefinedHandler,
    &undefinedHandler, &undefinedHandler, &undefinedHandler, &undefinedHandler,
    &undefinedHandler, &undefinedHandler, &undefinedHandler, &undefinedHandler,
    &undefinedHandler, &undefinedHandler, &undefinedHandler, &undefinedHandler,
    &undefinedHandler, &undefinedHandler, &undefinedHandler, &undefinedHandler,
    &undefinedHandler, &undefinedHandler, &undefinedHandler, &undefinedHandler,
    &undefinedHandler, &undefinedHandler, &undefinedHandler, &undefinedHandler,
    &undefinedHandler, &undefinedHandler, &undefinedHandler, &undefinedHandler,
    &undefinedHandler, &undefinedHandler, &undefinedHandler, &undefinedHandler,
    &undefinedHandler, &undefinedHandler, &undefinedHandler, &undefinedHandler,
    &undefinedHandler, &undefinedHandler, &undefinedHandler, &undefinedHandler,
    &undefinedHandler, &undefinedHandler, &undefinedHandler, &undefinedHandler,
    &undefinedHandler, &undefinedHandler, &undefinedHandler, &undefinedHandler,
    &undefinedHandler, &undefinedHandler, &undefinedHandler, &undefinedHandler,
    &undefinedHandler, &undefinedHandler, &undefinedHandler, &undefinedHandler,
    &undefinedHandler, &undefinedHandler, &undefinedHandler, &undefinedHandler,
    &undefinedHandler, &undefinedHandler, &undefinedHandler, &undefinedHandler,
    &undefinedHandler, &undefinedHandler, &undefinedHandler, &undefinedHandler,
    &undefinedHandler, &undefinedHandler, &undefinedHandler, &undefinedHandler,
    &undefinedHandler, &undefinedHandler, &undefinedHandler, &undefinedHandler,
    &undefinedHandler, &undefinedHandler, &undefinedHandler, &undefinedHandler,
    &undefinedHandler, &undefinedHandler, &undefinedHandler, &undefinedHandler,
    &undefinedHandler, &undefinedHandler, &undefinedHandler, &undefinedHandler,
    &undefinedHandler, &undefinedHandler, &undefinedHandler, &undefinedHandler,
    &undefinedHandler, &undefinedHandler, &undefinedHandler, &undefinedHandler,
    &undefinedHandler, &undefinedHandler, &undefinedHandler, &undefinedHandler,
    &undefinedHandler, &undefinedHandler, &undefinedHandler, &undefinedHandler,
    &undefinedHandler, &undefinedHandler, &undefinedHandler, &undefinedHandler,
    &undefinedHandler, &undefinedHandler, &undefinedHandler, &undefinedHandler,
    &undefinedHandler, &undefinedHandler, &undefinedHandler, &undefinedHandler,
    &undefinedHandler, &undefinedHandler, &undefinedHandler, &undefinedHandler,
    &undefinedHandler, &undefinedHandler, &undefinedHandler, &undefinedHandler,
    &undefinedHandler, &undefinedHandler, &undefinedHandler, &undefinedHandler,
};

pub fn main() void {
	var cpu = CPU.init();

	cpu.memory[0] = 0x2A; cpu.memory[1] = 0x40;  // LDI R0, 42
    cpu.memory[2] = 0x00; cpu.memory[3] = 0x12;  // ADD R1, R0, R0 (R1 = 84)
    cpu.memory[4] = 0x00; cpu.memory[5] = 0x72;  // PUSH R1
    cpu.memory[6] = 0x00; cpu.memory[7] = 0x84;  // POP R2
    cpu.memory[8] = 0x00; cpu.memory[9] = 0x00;  // NOP for ending program

    var steps: usize = 0;
    // run 5 steps to test
    while (steps < 5) : (steps += 1) {
    	cpu.step();
    }

    std.debug.print("after execution:\n", .{});
    std.debug.print("PC: {d}, SP: {x}\n", .{cpu.pc, cpu.sp});
    std.debug.print("R0: {d}, R1: {d}, R2: {d}\n", .{cpu.registers[0], cpu.registers[1], cpu.registers[2]});
}
