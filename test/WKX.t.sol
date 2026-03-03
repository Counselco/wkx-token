// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Test} from "forge-std/Test.sol";
import {WKX} from "../src/WKX.sol";

contract WKXTest is Test {
    WKX public token;

    address owner = address(0xA);
    address alice = address(0xB);
    address bob   = address(0xC);

    function setUp() public {
        vm.prank(owner);
        token = new WKX(owner);
    }

    // ── Deployment ────────────────────────────────────────

    function test_name() public view {
        assertEq(token.name(), "Wrapped ChronX");
    }

    function test_symbol() public view {
        assertEq(token.symbol(), "wKX");
    }

    function test_decimals() public view {
        assertEq(token.decimals(), 6);
    }

    function test_ownerIsCorrect() public view {
        assertEq(token.owner(), owner);
    }

    function test_initialSupplyIsZero() public view {
        assertEq(token.totalSupply(), 0);
    }

    // ── Minting ──────────────────────────────────────────

    function test_ownerCanMint() public {
        vm.prank(owner);
        token.mint(alice, 1_000_000); // 1 wKX

        assertEq(token.balanceOf(alice), 1_000_000);
        assertEq(token.totalSupply(), 1_000_000);
    }

    function test_mintEmitsBridgeMint() public {
        vm.prank(owner);
        vm.expectEmit(true, false, false, true);
        emit WKX.BridgeMint(alice, 5_000_000);
        token.mint(alice, 5_000_000);
    }

    function test_nonOwnerCannotMint() public {
        vm.prank(alice);
        vm.expectRevert();
        token.mint(alice, 1_000_000);
    }

    // ── Burning ──────────────────────────────────────────

    function test_holderCanBurn() public {
        // Give Alice 10 wKX
        vm.prank(owner);
        token.mint(alice, 10_000_000);

        // Alice burns 3 wKX
        vm.prank(alice);
        token.burn(3_000_000);

        assertEq(token.balanceOf(alice), 7_000_000);
        assertEq(token.totalSupply(), 7_000_000);
    }

    function test_burnEmitsBridgeBurn() public {
        vm.prank(owner);
        token.mint(alice, 5_000_000);

        vm.prank(alice);
        vm.expectEmit(true, false, false, true);
        emit WKX.BridgeBurn(alice, 5_000_000);
        token.burn(5_000_000);
    }

    function test_cannotBurnMoreThanBalance() public {
        vm.prank(owner);
        token.mint(alice, 1_000_000);

        vm.prank(alice);
        vm.expectRevert();
        token.burn(2_000_000); // Trying to burn more than she has
    }

    // ── Transfers ────────────────────────────────────────

    function test_transfer() public {
        vm.prank(owner);
        token.mint(alice, 10_000_000);

        vm.prank(alice);
        token.transfer(bob, 4_000_000);

        assertEq(token.balanceOf(alice), 6_000_000);
        assertEq(token.balanceOf(bob), 4_000_000);
    }

    function test_approve_and_transferFrom() public {
        vm.prank(owner);
        token.mint(alice, 10_000_000);

        vm.prank(alice);
        token.approve(bob, 3_000_000);

        vm.prank(bob);
        token.transferFrom(alice, bob, 3_000_000);

        assertEq(token.balanceOf(alice), 7_000_000);
        assertEq(token.balanceOf(bob), 3_000_000);
    }

    // ── Ownership ────────────────────────────────────────

    function test_ownerCanTransferOwnership() public {
        vm.prank(owner);
        token.transferOwnership(alice);

        assertEq(token.owner(), alice);

        // Alice can now mint
        vm.prank(alice);
        token.mint(bob, 1_000_000);
        assertEq(token.balanceOf(bob), 1_000_000);

        // Old owner can no longer mint
        vm.prank(owner);
        vm.expectRevert();
        token.mint(bob, 1_000_000);
    }

    // ── Large amounts ────────────────────────────────────

    function test_mintLargeAmount() public {
        // 166,667 wKX (the initial liquidity pool amount)
        uint256 amount = 166_667 * 1e6;
        vm.prank(owner);
        token.mint(alice, amount);

        assertEq(token.balanceOf(alice), amount);
        assertEq(token.totalSupply(), amount);
    }
}
