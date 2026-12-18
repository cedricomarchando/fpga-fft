library ieee;
library work;
use ieee.numeric_std.all;
use ieee.std_logic_1164.all;
use work.fft_types.all;

-- Two-bank frame buffer for circular bin reordering.
-- Positive shift moves bin j to bin (j + shift) mod frameSize.
entity fifo is
	generic(
		frameSize: integer := 256;
		memoryDepth: integer := 512);
	port(
		clk: in std_logic;
		rst: in std_logic;
		shift_bins: in unsigned(7 downto 0);
		din: in complex;
		din_valid: in std_logic;
		dout: out complex;
		dout_valid: out std_logic);
end entity;

architecture ar of fifo is
	type complex_memory is array(0 to memoryDepth-1) of complex;

	signal memory: complex_memory;
	signal write_bank: std_logic := '0';
	signal write_count: integer range 0 to frameSize-1 := 0;
	signal read_bank: std_logic := '0';
	signal read_count: integer range 0 to frameSize-1 := 0;
	signal reading: std_logic := '0';
	signal read_pending: std_logic := '0';
	signal pending_bank: std_logic := '0';

	function bank_offset(bank: std_logic) return integer is
	begin
		if bank = '1' then
			return frameSize;
		else
			return 0;
		end if;
	end function;

	function mod_frame(value: integer) return integer is
		variable result: integer;
	begin
		result := value mod frameSize;
		if result < 0 then
			result := result + frameSize;
		end if;
		return result;
	end function;
begin
	assert memoryDepth >= 2*frameSize
		report "FIFO memoryDepth must be at least twice frameSize"
		severity error;

	process(clk)
		variable completed_bank: std_logic;
		variable source_count: integer;
	begin
		if rising_edge(clk) then
			if rst = '1' then
				write_bank <= '0';
				write_count <= 0;
				read_bank <= '0';
				read_count <= 0;
				reading <= '0';
				read_pending <= '0';
				pending_bank <= '0';
				dout_valid <= '0';
			else
				dout_valid <= '0';

				if din_valid = '1' then
					memory(bank_offset(write_bank) + write_count) <= din;

					if write_count = frameSize-1 then
						completed_bank := write_bank;
						write_bank <= not write_bank;
						write_count <= 0;

						if reading = '0' then
							read_bank <= completed_bank;
							read_count <= 0;
							reading <= '1';
						else
							pending_bank <= completed_bank;
							read_pending <= '1';
						end if;
					else
						write_count <= write_count + 1;
					end if;
				end if;

				if reading = '1' then
					source_count := mod_frame(read_count - to_integer(shift_bins));
					dout <= memory(bank_offset(read_bank) + source_count);
					dout_valid <= '1';

					if read_count = frameSize-1 then
						read_count <= 0;
						if read_pending = '1' then
							read_bank <= pending_bank;
							read_pending <= '0';
						else
							reading <= '0';
						end if;
					else
						read_count <= read_count + 1;
					end if;
				end if;
			end if;
		end if;
	end process;
end ar;
