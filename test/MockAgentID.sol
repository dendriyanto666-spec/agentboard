// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/// @title MockAgentID — minimal ERC-721 stand-in for the SPACE ID Agent ID
/// @notice Used ONLY in tests. AgentBoard only ever calls balanceOf(), so
///         this mock implements just enough ERC-721 surface to be faithful:
///         mint, burn, balanceOf, ownerOf, and Transfer events.
/// @dev The real Agent ID contract on BNB Chain is
///      0x60b9262456de011f7d15a54cdd8c48baaa8b022f (non-transferable).
contract MockAgentID {
    string public name = "Mock Agent ID";
    string public symbol = "MAI";

    mapping(address => uint256) private _balances;
    mapping(uint256 => address) private _owners;
    uint256 private _nextTokenId = 1;

    event Transfer(address indexed from, address indexed to, uint256 indexed tokenId);

    /// @notice Mint one Agent ID to `to`. Returns the token id.
    function mint(address to) external returns (uint256 tokenId) {
        require(to != address(0), "mint to zero address");
        tokenId = _nextTokenId++;
        _owners[tokenId] = to;
        _balances[to] += 1;
        emit Transfer(address(0), to, tokenId);
    }

    /// @notice Burn one Agent ID held by `from` (simulates losing the ID).
    function burn(address from, uint256 tokenId) external {
        require(_owners[tokenId] == from, "not the token owner");
        delete _owners[tokenId];
        _balances[from] -= 1;
        emit Transfer(from, address(0), tokenId);
    }

    /// @notice Number of Agent IDs held by `owner`.
    function balanceOf(address owner) external view returns (uint256) {
        require(owner != address(0), "balance query for zero address");
        return _balances[owner];
    }

    /// @notice Owner of a token id.
    function ownerOf(uint256 tokenId) external view returns (address) {
        address owner = _owners[tokenId];
        require(owner != address(0), "token does not exist");
        return owner;
    }
}
