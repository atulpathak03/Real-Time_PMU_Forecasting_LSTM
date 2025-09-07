function crc = crc_client_compatible(data)
%CRC_CLIENT_COMPATIBLE Compatibility wrapper for SADF CRC calculation.
%   This wraps the existing crc_16_CCITT_8bit(data) implementation provided
%   by the SADF library (Matija Naglic et al.), so older/newer code that
%   calls "crc_client_compatible" will work without modification.
%
%   INPUT:
%       data : uint8 row/column vector of bytes over which to compute CRC
%   OUTPUT:
%       crc  : uint16 CRC value (big-endian packing happens at call site)

    % Ensure type is uint8 for the original function
    if ~isa(data, 'uint8')
        data = uint8(data);
    end

    % Delegate to original implementation
    crc = crc_16_CCITT_8bit(data);
end
