// SPDX-License-Identifier: MIT
pragma solidity ^0.8.26;

import {Test, console2} from "forge-std/Test.sol";
import {SoulboundToken} from "../src/SoulboundToken.sol";

contract SoulboundTokenTest is Test {
    SoulboundToken public sbt;

    address owner = address(this);
    address alice = address(0xA11CE);
    address bob = address(0xB0B);
    address charlie = address(0xC);

    function setUp() public {
        sbt = new SoulboundToken("Credentials", "CRED");
    }

    /*//////////////////////////////////////////////////////////////
                            BASIC TESTS
    //////////////////////////////////////////////////////////////*/

    function test_Metadata() public view {
        assertEq(sbt.name(), "Credentials");
        assertEq(sbt.symbol(), "CRED");
        assertEq(sbt.owner(), owner);
        assertTrue(sbt.isMinter(owner));
    }

    function test_SupportsInterfaces() public view {
        // ERC-165
        assertTrue(sbt.supportsInterface(0x01ffc9a7));
        // ERC-721
        assertTrue(sbt.supportsInterface(0x80ac58cd));
        // ERC-721 Metadata
        assertTrue(sbt.supportsInterface(0x5b5e139f));
        // EIP-5192 Soulbound
        assertTrue(sbt.supportsInterface(0xb45a3c0e));
        // Random interface
        assertFalse(sbt.supportsInterface(0x12345678));
    }

    /*//////////////////////////////////////////////////////////////
                            MINTING TESTS
    //////////////////////////////////////////////////////////////*/

    function test_Mint() public {
        sbt.mint(alice, 1, "ipfs://QmTest");

        assertEq(sbt.ownerOf(1), alice);
        assertEq(sbt.balanceOf(alice), 1);
        assertEq(sbt.tokenURI(1), "ipfs://QmTest");
        assertEq(sbt.totalSupply(), 1);
        assertTrue(sbt.exists(1));
    }

    function test_MintEmitsEvents() public {
        vm.expectEmit(true, true, true, false);
        emit SoulboundToken.Transfer(address(0), alice, 1);

        vm.expectEmit(true, false, false, false);
        emit SoulboundToken.Locked(1);

        sbt.mint(alice, 1, "ipfs://QmTest");
    }

    function test_MintMultipleTokens() public {
        sbt.mint(alice, 1, "ipfs://1");
        sbt.mint(alice, 2, "ipfs://2");
        sbt.mint(bob, 3, "ipfs://3");

        assertEq(sbt.balanceOf(alice), 2);
        assertEq(sbt.balanceOf(bob), 1);
        assertEq(sbt.totalSupply(), 3);
    }

    function test_MintRevertNotMinter() public {
        vm.prank(alice);
        vm.expectRevert(SoulboundToken.NotMinter.selector);
        sbt.mint(bob, 1, "ipfs://test");
    }

    function test_MintRevertZeroAddress() public {
        vm.expectRevert(SoulboundToken.InvalidRecipient.selector);
        sbt.mint(address(0), 1, "ipfs://test");
    }

    function test_MintRevertAlreadyMinted() public {
        sbt.mint(alice, 1, "ipfs://test");

        vm.expectRevert(SoulboundToken.AlreadyMinted.selector);
        sbt.mint(bob, 1, "ipfs://test2");
    }

    /*//////////////////////////////////////////////////////////////
                         BATCH MINTING TESTS
    //////////////////////////////////////////////////////////////*/

    function test_BatchMint() public {
        address[] memory recipients = new address[](3);
        uint256[] memory tokenIds = new uint256[](3);
        string[] memory uris = new string[](3);

        recipients[0] = alice;
        recipients[1] = bob;
        recipients[2] = charlie;

        tokenIds[0] = 1;
        tokenIds[1] = 2;
        tokenIds[2] = 3;

        uris[0] = "ipfs://1";
        uris[1] = "ipfs://2";
        uris[2] = "ipfs://3";

        sbt.batchMint(recipients, tokenIds, uris);

        assertEq(sbt.ownerOf(1), alice);
        assertEq(sbt.ownerOf(2), bob);
        assertEq(sbt.ownerOf(3), charlie);
        assertEq(sbt.totalSupply(), 3);
    }

    function test_BatchMintRevertNotMinter() public {
        address[] memory recipients = new address[](1);
        uint256[] memory tokenIds = new uint256[](1);
        string[] memory uris = new string[](1);

        recipients[0] = alice;
        tokenIds[0] = 1;
        uris[0] = "ipfs://1";

        vm.prank(alice);
        vm.expectRevert(SoulboundToken.NotMinter.selector);
        sbt.batchMint(recipients, tokenIds, uris);
    }

    /*//////////////////////////////////////////////////////////////
                         SOULBOUND TESTS
    //////////////////////////////////////////////////////////////*/

    function test_Locked() public {
        sbt.mint(alice, 1, "ipfs://test");
        assertTrue(sbt.locked(1));
    }

    function test_LockedRevertNotFound() public {
        vm.expectRevert(SoulboundToken.TokenNotFound.selector);
        sbt.locked(999);
    }

    function test_TransferFromReverts() public {
        sbt.mint(alice, 1, "ipfs://test");

        vm.prank(alice);
        vm.expectRevert(SoulboundToken.Soulbound.selector);
        sbt.transferFrom(alice, bob, 1);
    }

    function test_SafeTransferFromReverts() public {
        sbt.mint(alice, 1, "ipfs://test");

        vm.prank(alice);
        vm.expectRevert(SoulboundToken.Soulbound.selector);
        sbt.safeTransferFrom(alice, bob, 1);
    }

    function test_SafeTransferFromWithDataReverts() public {
        sbt.mint(alice, 1, "ipfs://test");

        vm.prank(alice);
        vm.expectRevert(SoulboundToken.Soulbound.selector);
        sbt.safeTransferFrom(alice, bob, 1, "");
    }

    function test_ApproveReverts() public {
        sbt.mint(alice, 1, "ipfs://test");

        vm.prank(alice);
        vm.expectRevert(SoulboundToken.Soulbound.selector);
        sbt.approve(bob, 1);
    }

    function test_SetApprovalForAllReverts() public {
        vm.prank(alice);
        vm.expectRevert(SoulboundToken.Soulbound.selector);
        sbt.setApprovalForAll(bob, true);
    }

    function test_GetApprovedReturnsZero() public view {
        assertEq(sbt.getApproved(1), address(0));
    }

    function test_IsApprovedForAllReturnsFalse() public view {
        assertFalse(sbt.isApprovedForAll(alice, bob));
    }

    /*//////////////////////////////////////////////////////////////
                            BURNING TESTS
    //////////////////////////////////////////////////////////////*/

    function test_Burn() public {
        sbt.mint(alice, 1, "ipfs://test");

        vm.prank(alice);
        sbt.burn(1);

        assertFalse(sbt.exists(1));
        assertEq(sbt.balanceOf(alice), 0);
        assertEq(sbt.totalSupply(), 0);
    }

    function test_BurnRevertNotOwner() public {
        sbt.mint(alice, 1, "ipfs://test");

        vm.prank(bob);
        vm.expectRevert(SoulboundToken.NotOwner.selector);
        sbt.burn(1);
    }

    function test_BurnRevertNotFound() public {
        vm.prank(alice);
        vm.expectRevert(SoulboundToken.TokenNotFound.selector);
        sbt.burn(999);
    }

    /*//////////////////////////////////////////////////////////////
                            REVOKE TESTS
    //////////////////////////////////////////////////////////////*/

    function test_Revoke() public {
        sbt.mint(alice, 1, "ipfs://test");

        sbt.revoke(1);

        assertFalse(sbt.exists(1));
        assertEq(sbt.balanceOf(alice), 0);
        assertEq(sbt.totalSupply(), 0);
    }

    function test_RevokeRevertNotMinter() public {
        sbt.mint(alice, 1, "ipfs://test");

        vm.prank(bob);
        vm.expectRevert(SoulboundToken.NotMinter.selector);
        sbt.revoke(1);
    }

    function test_RevokeRevertNotFound() public {
        vm.expectRevert(SoulboundToken.TokenNotFound.selector);
        sbt.revoke(999);
    }

    /*//////////////////////////////////////////////////////////////
                           ADMIN TESTS
    //////////////////////////////////////////////////////////////*/

    function test_SetTokenURI() public {
        sbt.mint(alice, 1, "ipfs://old");
        sbt.setTokenURI(1, "ipfs://new");

        assertEq(sbt.tokenURI(1), "ipfs://new");
    }

    function test_SetTokenURIRevertNotMinter() public {
        sbt.mint(alice, 1, "ipfs://old");

        vm.prank(alice);
        vm.expectRevert(SoulboundToken.NotMinter.selector);
        sbt.setTokenURI(1, "ipfs://new");
    }

    function test_SetMinter() public {
        assertFalse(sbt.isMinter(alice));

        sbt.setMinter(alice, true);
        assertTrue(sbt.isMinter(alice));

        // Alice can now mint
        vm.prank(alice);
        sbt.mint(bob, 1, "ipfs://test");
        assertEq(sbt.ownerOf(1), bob);

        // Remove minter
        sbt.setMinter(alice, false);
        assertFalse(sbt.isMinter(alice));
    }

    function test_SetMinterRevertNotOwner() public {
        vm.prank(alice);
        vm.expectRevert(SoulboundToken.NotOwner.selector);
        sbt.setMinter(bob, true);
    }

    function test_TransferOwnership() public {
        sbt.transferOwnership(alice);
        assertEq(sbt.owner(), alice);

        // Old owner can't set minter
        vm.expectRevert(SoulboundToken.NotOwner.selector);
        sbt.setMinter(bob, true);

        // New owner can
        vm.prank(alice);
        sbt.setMinter(bob, true);
        assertTrue(sbt.isMinter(bob));
    }

    function test_TransferOwnershipRevertNotOwner() public {
        vm.prank(alice);
        vm.expectRevert(SoulboundToken.NotOwner.selector);
        sbt.transferOwnership(bob);
    }

    function test_TransferOwnershipRevertZeroAddress() public {
        vm.expectRevert(SoulboundToken.InvalidRecipient.selector);
        sbt.transferOwnership(address(0));
    }

    /*//////////////////////////////////////////////////////////////
                            VIEW TESTS
    //////////////////////////////////////////////////////////////*/

    function test_OwnerOfRevertNotFound() public {
        vm.expectRevert(SoulboundToken.TokenNotFound.selector);
        sbt.ownerOf(999);
    }

    function test_BalanceOfRevertZeroAddress() public {
        vm.expectRevert(SoulboundToken.InvalidRecipient.selector);
        sbt.balanceOf(address(0));
    }

    function test_TokenURIRevertNotFound() public {
        vm.expectRevert(SoulboundToken.TokenNotFound.selector);
        sbt.tokenURI(999);
    }

    function test_GetOwners() public {
        sbt.mint(alice, 1, "ipfs://1");
        sbt.mint(bob, 2, "ipfs://2");

        uint256[] memory tokenIds = new uint256[](3);
        tokenIds[0] = 1;
        tokenIds[1] = 2;
        tokenIds[2] = 999; // Non-existent

        address[] memory owners = sbt.getOwners(tokenIds);

        assertEq(owners[0], alice);
        assertEq(owners[1], bob);
        assertEq(owners[2], address(0));
    }

    /*//////////////////////////////////////////////////////////////
                           FUZZ TESTS
    //////////////////////////////////////////////////////////////*/

    function testFuzz_Mint(address to, uint256 tokenId, string calldata uri) public {
        vm.assume(to != address(0));

        sbt.mint(to, tokenId, uri);

        assertEq(sbt.ownerOf(tokenId), to);
        assertEq(sbt.tokenURI(tokenId), uri);
        assertTrue(sbt.locked(tokenId));
    }

    function testFuzz_BurnOwnToken(address to, uint256 tokenId) public {
        vm.assume(to != address(0));

        sbt.mint(to, tokenId, "");

        vm.prank(to);
        sbt.burn(tokenId);

        assertFalse(sbt.exists(tokenId));
    }

    function testFuzz_CannotTransfer(address from, address to, uint256 tokenId) public {
        vm.assume(from != address(0));
        vm.assume(to != address(0));

        sbt.mint(from, tokenId, "");

        vm.prank(from);
        vm.expectRevert(SoulboundToken.Soulbound.selector);
        sbt.transferFrom(from, to, tokenId);
    }
}
