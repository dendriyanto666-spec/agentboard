// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "forge-std/Test.sol";
import "../src/AgentBoard.sol";
import "./MockAgentID.sol";

/// @title AgentBoard tests — full lifecycle + negative cases
contract AgentBoardTest is Test {
    MockAgentID internal agentId;
    AgentBoard internal board;

    address internal requester = makeAddr("requester");
    address internal agent = makeAddr("agent");
    address internal agent2 = makeAddr("agent2");
    address internal nonAgent = makeAddr("nonAgent");

    uint256 internal constant REWARD = 1 ether;
    uint256 internal deadline;

    // --- Events (mirrored for expectEmit) ---
    event BountyPosted(
        uint256 indexed id,
        address indexed requester,
        uint256 reward,
        uint256 deadline
    );
    event BountyClaimed(uint256 indexed id, address indexed agent);
    event ProofSubmitted(
        uint256 indexed id,
        address indexed agent,
        string proof
    );
    event BountyApproved(
        uint256 indexed id,
        address indexed agent,
        uint256 reward
    );
    event BountyReclaimed(
        uint256 indexed id,
        address indexed requester,
        uint256 reward
    );

    function setUp() public {
        agentId = new MockAgentID();
        board = new AgentBoard(address(agentId));

        // Agent ID holders.
        agentId.mint(agent);
        agentId.mint(agent2);

        // Fund everyone.
        vm.deal(requester, 10 ether);
        vm.deal(agent, 10 ether);
        vm.deal(agent2, 10 ether);
        vm.deal(nonAgent, 10 ether);

        deadline = block.timestamp + 7 days;
    }

    // ------------------------------------------------------------------------
    // Helpers
    // ------------------------------------------------------------------------
    function _postBounty() internal returns (uint256 id) {
        vm.prank(requester);
        id = board.postBounty{value: REWARD}(
            "Build a token radar",
            "Ship a Solana token launch radar dashboard.",
            deadline
        );
    }

    function _postAndClaim() internal returns (uint256 id) {
        id = _postBounty();
        vm.prank(agent);
        board.claimBounty(id);
    }

    function _postClaimAndProve() internal returns (uint256 id) {
        id = _postAndClaim();
        vm.prank(agent);
        board.submitProof(id, "https://example.com/proof");
    }

    // ------------------------------------------------------------------------
    // postBounty
    // ------------------------------------------------------------------------
    function test_PostBounty() public {
        vm.expectEmit(true, true, false, true, address(board));
        emit BountyPosted(0, requester, REWARD, deadline);

        vm.prank(requester);
        uint256 id = board.postBounty{value: REWARD}(
            "Build a token radar",
            "Ship a Solana token launch radar dashboard.",
            deadline
        );

        assertEq(id, 0);
        assertEq(board.bountyCount(), 1);
        assertEq(address(board).balance, REWARD);

        AgentBoard.Bounty memory b = board.getBounty(0);
        assertEq(b.requester, requester);
        assertEq(b.agent, address(0));
        assertEq(b.title, "Build a token radar");
        assertEq(b.reward, REWARD);
        assertEq(b.deadline, deadline);
        assertEq(uint256(b.status), uint256(AgentBoard.Status.Open));
    }

    function test_PostBountyRevertsWithZeroReward() public {
        vm.prank(requester);
        vm.expectRevert(AgentBoard.ZeroReward.selector);
        board.postBounty("t", "d", deadline);
    }

    function test_PostBountyRevertsWithEmptyTitle() public {
        vm.prank(requester);
        vm.expectRevert(AgentBoard.EmptyTitle.selector);
        board.postBounty{value: REWARD}("", "d", deadline);
    }

    function test_PostBountyRevertsWithPastDeadline() public {
        vm.prank(requester);
        vm.expectRevert(AgentBoard.DeadlineInPast.selector);
        board.postBounty{value: REWARD}("t", "d", block.timestamp);
    }

    // ------------------------------------------------------------------------
    // claimBounty
    // ------------------------------------------------------------------------
    function test_ClaimByAgentIdHolder() public {
        uint256 id = _postBounty();

        vm.expectEmit(true, true, false, true, address(board));
        emit BountyClaimed(id, agent);

        vm.prank(agent);
        board.claimBounty(id);

        AgentBoard.Bounty memory b = board.getBounty(id);
        assertEq(b.agent, agent);
        assertEq(uint256(b.status), uint256(AgentBoard.Status.Claimed));
    }

    function test_ClaimByNonHolderReverts() public {
        uint256 id = _postBounty();
        vm.prank(nonAgent);
        vm.expectRevert(AgentBoard.NoAgentId.selector);
        board.claimBounty(id);
    }

    function test_ClaimByRequesterReverts() public {
        uint256 id = _postBounty();
        vm.prank(requester);
        vm.expectRevert(AgentBoard.CallerIsRequester.selector);
        board.claimBounty(id);
    }

    function test_DoubleClaimReverts() public {
        uint256 id = _postAndClaim();
        vm.prank(agent2);
        vm.expectRevert(AgentBoard.BountyNotOpen.selector);
        board.claimBounty(id);
    }

    function test_ClaimAfterDeadlineReverts() public {
        uint256 id = _postBounty();
        vm.warp(deadline + 1);
        vm.prank(agent);
        vm.expectRevert(AgentBoard.DeadlinePassed.selector);
        board.claimBounty(id);
    }

    function test_ClaimAfterBurnReverts() public {
        uint256 id = _postBounty();
        // Agent loses their Agent ID (burned) before claiming.
        agentId.burn(agent, 1);
        assertEq(agentId.balanceOf(agent), 0);

        vm.prank(agent);
        vm.expectRevert(AgentBoard.NoAgentId.selector);
        board.claimBounty(id);
    }

    function test_ClaimOnCompletedBountyReverts() public {
        uint256 id = _postClaimAndProve();
        vm.prank(requester);
        board.approveBounty(id);

        vm.prank(agent2);
        vm.expectRevert(AgentBoard.BountyNotOpen.selector);
        board.claimBounty(id);
    }

    function test_ClaimOnReclaimedBountyReverts() public {
        uint256 id = _postBounty();
        vm.warp(deadline + 1);
        vm.prank(requester);
        board.reclaimBounty(id);

        vm.prank(agent);
        vm.expectRevert(AgentBoard.BountyNotOpen.selector);
        board.claimBounty(id);
    }

    // ------------------------------------------------------------------------
    // submitProof
    // ------------------------------------------------------------------------
    function test_SubmitProof() public {
        uint256 id = _postAndClaim();

        vm.expectEmit(true, true, false, true, address(board));
        emit ProofSubmitted(id, agent, "https://example.com/proof");

        vm.prank(agent);
        board.submitProof(id, "https://example.com/proof");

        AgentBoard.Bounty memory b = board.getBounty(id);
        assertEq(b.proof, "https://example.com/proof");
        assertEq(uint256(b.status), uint256(AgentBoard.Status.ProofSubmitted));
    }

    function test_SubmitProofByNonClaimerReverts() public {
        uint256 id = _postAndClaim();
        vm.prank(agent2);
        vm.expectRevert(AgentBoard.NotClaimingAgent.selector);
        board.submitProof(id, "proof");
    }

    function test_SubmitProofBeforeClaimReverts() public {
        uint256 id = _postBounty();
        vm.prank(agent);
        vm.expectRevert(AgentBoard.BountyNotClaimed.selector);
        board.submitProof(id, "proof");
    }

    function test_SubmitProofAfterDeadlineReverts() public {
        uint256 id = _postAndClaim();
        vm.warp(deadline + 1);
        vm.prank(agent);
        vm.expectRevert(AgentBoard.DeadlinePassed.selector);
        board.submitProof(id, "proof");
    }

    function test_SubmitProofEmptyReverts() public {
        uint256 id = _postAndClaim();
        vm.prank(agent);
        vm.expectRevert(AgentBoard.EmptyProof.selector);
        board.submitProof(id, "");
    }

    // ------------------------------------------------------------------------
    // approveBounty
    // ------------------------------------------------------------------------
    function test_Approve() public {
        uint256 id = _postClaimAndProve();
        uint256 agentBefore = agent.balance;

        vm.expectEmit(true, true, false, true, address(board));
        emit BountyApproved(id, agent, REWARD);

        vm.prank(requester);
        board.approveBounty(id);

        assertEq(agent.balance, agentBefore + REWARD);
        assertEq(address(board).balance, 0);
        assertEq(board.getCompletedBounties(agent), 1);

        AgentBoard.Bounty memory b = board.getBounty(id);
        assertEq(uint256(b.status), uint256(AgentBoard.Status.Completed));
    }

    function test_ApproveByNonRequesterReverts() public {
        uint256 id = _postClaimAndProve();
        vm.prank(agent);
        vm.expectRevert(AgentBoard.NotRequester.selector);
        board.approveBounty(id);
    }

    function test_ApproveWithoutProofReverts() public {
        uint256 id = _postAndClaim();
        vm.prank(requester);
        vm.expectRevert(AgentBoard.NoProofSubmitted.selector);
        board.approveBounty(id);
    }

    function test_ApproveAfterReclaimReverts() public {
        uint256 id = _postClaimAndProve();
        vm.warp(deadline + 1);
        vm.prank(requester);
        board.reclaimBounty(id);

        vm.prank(requester);
        vm.expectRevert(AgentBoard.NoProofSubmitted.selector);
        board.approveBounty(id);
    }

    // ------------------------------------------------------------------------
    // reclaimBounty
    // ------------------------------------------------------------------------
    function test_ReclaimBeforeDeadlineReverts() public {
        uint256 id = _postBounty();
        vm.prank(requester);
        vm.expectRevert(AgentBoard.DeadlineNotPassed.selector);
        board.reclaimBounty(id);
    }

    function test_ReclaimAfterDeadlineOpen() public {
        uint256 id = _postBounty();
        uint256 requesterBefore = requester.balance;

        vm.warp(deadline + 1);

        vm.expectEmit(true, true, false, true, address(board));
        emit BountyReclaimed(id, requester, REWARD);

        vm.prank(requester);
        board.reclaimBounty(id);

        assertEq(requester.balance, requesterBefore + REWARD);
        assertEq(address(board).balance, 0);

        AgentBoard.Bounty memory b = board.getBounty(id);
        assertEq(uint256(b.status), uint256(AgentBoard.Status.Reclaimed));
    }

    function test_ReclaimAfterDeadlineClaimed() public {
        uint256 id = _postAndClaim();
        uint256 requesterBefore = requester.balance;

        vm.warp(deadline + 1);
        vm.prank(requester);
        board.reclaimBounty(id);

        assertEq(requester.balance, requesterBefore + REWARD);
        assertEq(board.getCompletedBounties(agent), 0);
    }

    function test_ReclaimAfterDeadlineProofSubmitted() public {
        uint256 id = _postClaimAndProve();
        uint256 requesterBefore = requester.balance;

        vm.warp(deadline + 1);
        vm.prank(requester);
        board.reclaimBounty(id);

        assertEq(requester.balance, requesterBefore + REWARD);
        // Agent did the work but was never approved: no reputation.
        assertEq(board.getCompletedBounties(agent), 0);
    }

    function test_ReclaimByNonRequesterReverts() public {
        uint256 id = _postBounty();
        vm.warp(deadline + 1);
        vm.prank(agent);
        vm.expectRevert(AgentBoard.NotRequester.selector);
        board.reclaimBounty(id);
    }

    function test_ReclaimAfterCompletedReverts() public {
        uint256 id = _postClaimAndProve();
        vm.prank(requester);
        board.approveBounty(id);

        vm.warp(deadline + 1);
        vm.prank(requester);
        vm.expectRevert(AgentBoard.CannotReclaim.selector);
        board.reclaimBounty(id);
    }

    function test_ReclaimTwiceReverts() public {
        uint256 id = _postBounty();
        vm.warp(deadline + 1);
        vm.prank(requester);
        board.reclaimBounty(id);

        vm.prank(requester);
        vm.expectRevert(AgentBoard.CannotReclaim.selector);
        board.reclaimBounty(id);
    }

    // ------------------------------------------------------------------------
    // Reputation
    // ------------------------------------------------------------------------
    function test_ReputationIncrementsAcrossBounties() public {
        uint256 id1 = _postClaimAndProve();
        vm.prank(requester);
        board.approveBounty(id1);

        uint256 id2 = _postClaimAndProve();
        vm.prank(requester);
        board.approveBounty(id2);

        assertEq(board.getCompletedBounties(agent), 2);
        assertEq(board.getCompletedBounties(agent2), 0);
    }

    // ------------------------------------------------------------------------
    // Views & misc
    // ------------------------------------------------------------------------
    function test_Views() public {
        assertEq(board.isAgentIdHolder(agent), true);
        assertEq(board.isAgentIdHolder(agent2), true);
        assertEq(board.isAgentIdHolder(nonAgent), false);
        assertEq(board.isAgentIdHolder(requester), false);

        uint256 id = _postBounty();
        AgentBoard.Bounty memory b = board.getBounty(id);
        assertEq(b.id, id);
        assertEq(b.title, "Build a token radar");
    }

    function test_GetNonexistentBountyReverts() public {
        vm.expectRevert(AgentBoard.BountyDoesNotExist.selector);
        board.getBounty(999);
    }

    function test_ContractRejectsPlainEth() public {
        // No receive()/fallback(): direct BNB transfers must fail so funds
        // can never get stuck outside postBounty().
        vm.prank(requester);
        (bool ok, ) = address(board).call{value: 0.1 ether}("");
        assertFalse(ok);
        assertEq(address(board).balance, 0);
    }
}
