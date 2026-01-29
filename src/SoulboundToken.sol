// SPDX-License-Identifier: MIT
pragma solidity ^0.8.26;

/// @title SoulboundToken
/// @author Dragon Bot Z
/// @notice Non-transferable NFT for credentials, reputation, and identity
/// @dev Implements EIP-5192 for soulbound tokens (always locked)
contract SoulboundToken {
    /*//////////////////////////////////////////////////////////////
                                 EVENTS
    //////////////////////////////////////////////////////////////*/

    event Transfer(address indexed from, address indexed to, uint256 indexed tokenId);
    event Approval(address indexed owner, address indexed spender, uint256 indexed tokenId);
    event ApprovalForAll(address indexed owner, address indexed operator, bool approved);

    /// @notice EIP-5192: Emitted when a token is locked (soulbound)
    event Locked(uint256 tokenId);
    /// @notice EIP-5192: Emitted when a token is unlocked (not used for SBTs)
    event Unlocked(uint256 tokenId);

    /*//////////////////////////////////////////////////////////////
                                 ERRORS
    //////////////////////////////////////////////////////////////*/

    error NotOwner();
    error NotMinter();
    error TokenNotFound();
    error AlreadyMinted();
    error Soulbound();
    error InvalidRecipient();
    error Unauthorized();

    /*//////////////////////////////////////////////////////////////
                              STORAGE
    //////////////////////////////////////////////////////////////*/

    string public name;
    string public symbol;

    address public owner;
    mapping(address => bool) public isMinter;

    uint256 public totalSupply;

    /// @notice Token ID to owner address
    mapping(uint256 => address) internal _ownerOf;

    /// @notice Owner address to token count
    mapping(address => uint256) internal _balanceOf;

    /// @notice Token ID to token URI
    mapping(uint256 => string) internal _tokenURIs;

    /*//////////////////////////////////////////////////////////////
                             CONSTRUCTOR
    //////////////////////////////////////////////////////////////*/

    /// @notice Deploy a new Soulbound Token collection
    /// @param _name Token name
    /// @param _symbol Token symbol
    constructor(string memory _name, string memory _symbol) {
        name = _name;
        symbol = _symbol;
        owner = msg.sender;
        isMinter[msg.sender] = true;
    }

    /*//////////////////////////////////////////////////////////////
                            ERC-721 VIEW
    //////////////////////////////////////////////////////////////*/

    /// @notice Get the owner of a token
    /// @param tokenId Token ID to query
    /// @return Owner address
    function ownerOf(uint256 tokenId) public view returns (address) {
        address tokenOwner = _ownerOf[tokenId];
        if (tokenOwner == address(0)) revert TokenNotFound();
        return tokenOwner;
    }

    /// @notice Get the token count for an address
    /// @param account Address to query
    /// @return Number of tokens owned
    function balanceOf(address account) public view returns (uint256) {
        if (account == address(0)) revert InvalidRecipient();
        return _balanceOf[account];
    }

    /// @notice Get the URI for a token
    /// @param tokenId Token ID to query
    /// @return Token URI string
    function tokenURI(uint256 tokenId) public view returns (string memory) {
        if (_ownerOf[tokenId] == address(0)) revert TokenNotFound();
        return _tokenURIs[tokenId];
    }

    /*//////////////////////////////////////////////////////////////
                           ERC-165 SUPPORT
    //////////////////////////////////////////////////////////////*/

    /// @notice Check interface support
    /// @param interfaceId Interface ID to check
    /// @return True if supported
    function supportsInterface(bytes4 interfaceId) public pure returns (bool) {
        return
            interfaceId == 0x01ffc9a7 || // ERC-165
            interfaceId == 0x80ac58cd || // ERC-721
            interfaceId == 0x5b5e139f || // ERC-721 Metadata
            interfaceId == 0xb45a3c0e;   // EIP-5192 (Soulbound)
    }

    /*//////////////////////////////////////////////////////////////
                         EIP-5192 SOULBOUND
    //////////////////////////////////////////////////////////////*/

    /// @notice Check if a token is locked (soulbound)
    /// @dev Always returns true for SBTs
    /// @param tokenId Token ID to check
    /// @return True if locked
    function locked(uint256 tokenId) public view returns (bool) {
        if (_ownerOf[tokenId] == address(0)) revert TokenNotFound();
        return true; // Always locked
    }

    /*//////////////////////////////////////////////////////////////
                     BLOCKED TRANSFER FUNCTIONS
    //////////////////////////////////////////////////////////////*/

    /// @notice Blocked - SBTs cannot be transferred
    function transferFrom(address, address, uint256) public pure {
        revert Soulbound();
    }

    /// @notice Blocked - SBTs cannot be transferred
    function safeTransferFrom(address, address, uint256) public pure {
        revert Soulbound();
    }

    /// @notice Blocked - SBTs cannot be transferred
    function safeTransferFrom(address, address, uint256, bytes calldata) public pure {
        revert Soulbound();
    }

    /// @notice Blocked - SBTs don't need approvals
    function approve(address, uint256) public pure {
        revert Soulbound();
    }

    /// @notice Blocked - SBTs don't need approvals
    function setApprovalForAll(address, bool) public pure {
        revert Soulbound();
    }

    /// @notice Returns zero - no approvals allowed
    function getApproved(uint256) public pure returns (address) {
        return address(0);
    }

    /// @notice Returns false - no operator approvals allowed
    function isApprovedForAll(address, address) public pure returns (bool) {
        return false;
    }

    /*//////////////////////////////////////////////////////////////
                            MINTING
    //////////////////////////////////////////////////////////////*/

    /// @notice Mint a new soulbound token
    /// @param to Recipient address (cannot transfer after)
    /// @param tokenId Unique token ID
    /// @param uri Token metadata URI
    function mint(address to, uint256 tokenId, string calldata uri) external {
        if (!isMinter[msg.sender]) revert NotMinter();
        if (to == address(0)) revert InvalidRecipient();
        if (_ownerOf[tokenId] != address(0)) revert AlreadyMinted();

        _ownerOf[tokenId] = to;
        _balanceOf[to]++;
        _tokenURIs[tokenId] = uri;
        totalSupply++;

        emit Transfer(address(0), to, tokenId);
        emit Locked(tokenId);
    }

    /// @notice Batch mint tokens to multiple recipients
    /// @param recipients Array of recipient addresses
    /// @param tokenIds Array of token IDs
    /// @param uris Array of token URIs
    function batchMint(
        address[] calldata recipients,
        uint256[] calldata tokenIds,
        string[] calldata uris
    ) external {
        if (!isMinter[msg.sender]) revert NotMinter();

        uint256 length = recipients.length;
        require(length == tokenIds.length && length == uris.length, "Length mismatch");

        for (uint256 i = 0; i < length; i++) {
            address to = recipients[i];
            uint256 tokenId = tokenIds[i];

            if (to == address(0)) revert InvalidRecipient();
            if (_ownerOf[tokenId] != address(0)) revert AlreadyMinted();

            _ownerOf[tokenId] = to;
            _balanceOf[to]++;
            _tokenURIs[tokenId] = uris[i];

            emit Transfer(address(0), to, tokenId);
            emit Locked(tokenId);
        }

        totalSupply += length;
    }

    /*//////////////////////////////////////////////////////////////
                            BURNING
    //////////////////////////////////////////////////////////////*/

    /// @notice Burn your own soulbound token
    /// @param tokenId Token ID to burn
    function burn(uint256 tokenId) external {
        address tokenOwner = _ownerOf[tokenId];
        if (tokenOwner == address(0)) revert TokenNotFound();
        if (tokenOwner != msg.sender) revert NotOwner();

        delete _ownerOf[tokenId];
        delete _tokenURIs[tokenId];
        _balanceOf[msg.sender]--;
        totalSupply--;

        emit Transfer(msg.sender, address(0), tokenId);
    }

    /// @notice Revoke (burn) someone's token - minter only
    /// @dev Useful for revoking credentials
    /// @param tokenId Token ID to revoke
    function revoke(uint256 tokenId) external {
        if (!isMinter[msg.sender]) revert NotMinter();

        address tokenOwner = _ownerOf[tokenId];
        if (tokenOwner == address(0)) revert TokenNotFound();

        delete _ownerOf[tokenId];
        delete _tokenURIs[tokenId];
        _balanceOf[tokenOwner]--;
        totalSupply--;

        emit Transfer(tokenOwner, address(0), tokenId);
    }

    /*//////////////////////////////////////////////////////////////
                          ADMIN FUNCTIONS
    //////////////////////////////////////////////////////////////*/

    /// @notice Update token URI - minter only
    /// @param tokenId Token ID to update
    /// @param uri New URI
    function setTokenURI(uint256 tokenId, string calldata uri) external {
        if (!isMinter[msg.sender]) revert NotMinter();
        if (_ownerOf[tokenId] == address(0)) revert TokenNotFound();
        _tokenURIs[tokenId] = uri;
    }

    /// @notice Add or remove a minter
    /// @param minter Address to update
    /// @param allowed Whether they can mint
    function setMinter(address minter, bool allowed) external {
        if (msg.sender != owner) revert NotOwner();
        isMinter[minter] = allowed;
    }

    /// @notice Transfer ownership
    /// @param newOwner New owner address
    function transferOwnership(address newOwner) external {
        if (msg.sender != owner) revert NotOwner();
        if (newOwner == address(0)) revert InvalidRecipient();
        owner = newOwner;
    }

    /*//////////////////////////////////////////////////////////////
                            VIEWS
    //////////////////////////////////////////////////////////////*/

    /// @notice Check if a token exists
    /// @param tokenId Token ID to check
    /// @return True if exists
    function exists(uint256 tokenId) external view returns (bool) {
        return _ownerOf[tokenId] != address(0);
    }

    /// @notice Get multiple token owners in one call
    /// @param tokenIds Array of token IDs
    /// @return owners Array of owner addresses
    function getOwners(uint256[] calldata tokenIds) external view returns (address[] memory owners) {
        owners = new address[](tokenIds.length);
        for (uint256 i = 0; i < tokenIds.length; i++) {
            owners[i] = _ownerOf[tokenIds[i]];
        }
    }
}
