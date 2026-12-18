library ieee;
library work;
use ieee.numeric_std.all;
use ieee.std_logic_1164.all;
use work.fft_types.all;

-- Two-frame circular FIFO used to reorder FFT bins before IFFT input.
-- Positive shift_bins values move bin j to bin (j + shift_bins) mod 256.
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
	signal write_ptr: unsigned(8 downto 0);
	signal read_addr: unsigned(8 downto 0);
	signal written_count: integer range 0 to frameSize;
	signal filled: std_logic;

	function mod_memory_depth(value: integer) return integer is
		variable result: integer;
	begin
		result := value mod memoryDepth;
		if result < 0 then
			result := result + memoryDepth;
		end if;
		return result;
	end function;
begin
	assert memoryDepth >= 2*frameSize
		report "FIFO memoryDepth must be at least twice frameSize"
		severity error;

	read_addr <= to_unsigned(mod_memory_depth(
		to_integer(write_ptr) - frameSize - to_integer(shift_bins)), 9);

	process(clk)
	begin
		if rising_edge(clk) then
			if rst = '1' then
				write_ptr <= (others=>'0');
				written_count <= 0;
				filled <= '0';
				dout_valid <= '0';
				for i in 0 to memoryDepth-1 loop
					memory(i).re <= (others=>'0');
					memory(i).im <= (others=>'0');
				end loop;
			else
				if din_valid = '1' then
					memory(to_integer(write_ptr)) <= din;
					write_ptr <= write_ptr + 1;
					if written_count < frameSize then
						written_count <= written_count + 1;
					end if;
				end if;

				if written_count = frameSize-1 and din_valid = '1' then
					filled <= '1';
				end if;

				dout_valid <= filled;
				if filled = '1' then
					dout <= memory(to_integer(read_addr));
				end if;
			end if;
		end if;
	end process;
end ar;
