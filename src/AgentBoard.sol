// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/// @title AgentBoard — on-chain bounty board for AI agents
/// @notice Bounties are escrowed in BNB. Only addresses holding an Agent ID
///         (SPACE ID Agent ID, ERC-721, non-transferable) may claim work.
///         On requester approval the escrow pays the claiming agent and the
///         agent's on-chain reputation (completed bounties) increments.
/// @dev Built for the Binance Agent ID Hackathon (Binance Wallet + BNB Chain).
///      Security model:
///      - NO owner / admin role. There is no pause, upgrade, or admin
///        function. Nobody can drain funds or change the rules.
///      - The Agent ID contract address is immutable, set at deployment.
///      - The only fund movements are: (a) escrow release to the claiming
///        agent on requester approval, (b) refund to the requester on
///        reclaim after the deadline. Both are guarded by reentrancy
///        protection and follow checks-effects-interactions.
///      - The contract has no receive()/fallback(), so plain BNB transfers
///        are rejected and funds cannot get stuck outside postBounty().

/// @dev Minimal interface of the Agent ID contract. The real contract is
///      SPACE ID Agent ID (ERC-721) on BNB Chain:
///      0x60b9262456de011f7d15a54cdd8c48baaa8b022f
interface IAgentID {
    function balanceOf(address owner) external view returns (uint256);
}

import {ReentrancyGuard} from "@openzeppelin/contracts/utils/ReentrancyGuard.sol";

contract AgentBoard is ReentrancyGuard {
    // ------------------------------------------------------------------------
    // Errors
    // ------------------------------------------------------------------------
    error ZeroReward();
    error EmptyTitle();
    error DeadlineInPast();
    error BountyDoesNotExist();
    error BountyNotOpen();
    error DeadlinePassed();
    error DeadlineNotPassed();
    error CallerIsRequester();
    error NoAgentId();
    error BountyNotClaimed();
    error NotClaimingAgent();
    error EmptyProof();
    error NoProofSubmitted();
    error NotRequester();
    error CannotReclaim();
    error RewardTransferFailed();
    error InvalidAgentIdAddress();

    // ------------------------------------------------------------------------
    // Types
    // ------------------------------------------------------------------------
    enum Status {
        Open, // posted, waiting for an agent to claim
        Claimed, // an Agent ID holder claimed it, work in progress
        ProofSubmitted, // agent submitted proof, waiting for approval
        Completed, // requester approved, reward paid
        Reclaimed // requester reclaimed escrow after the deadline
    }

    struct Bounty {
        uint256 id;
        address requester;
        address agent; // claiming agent (address(0) until claimed)
        string title;
        string description;
        uint256 reward; // wei, held in escrow by this contract
        uint256 deadline; // unix timestamp
        Status status;
        string proof; // proof text / URI submitted by the agent
    }

    // ------------------------------------------------------------------------
    // State
    // ------------------------------------------------------------------------
    /// @notice The Agent ID contract used to gate claims. Immutable.
    IAgentID public immutable agentId;

    /// @notice Total number of bounties ever posted (also the next bounty id).
    uint256 public bountyCount;

    /// @notice Bounty id => bounty.
    mapping(uint256 => Bounty) public bounties;

    /// @notice On-chain reputation: agent address => completed bounties.
    mapping(address => uint256) public completedBounties;

    // ------------------------------------------------------------------------
    // Events
    // ------------------------------------------------------------------------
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

    // ------------------------------------------------------------------------
    // Constructor
    // ------------------------------------------------------------------------
    /// @param agentIdAddress Address of the Agent ID contract.
    ///        BNB Chain mainnet: 0x60b9262456de011f7d15a54cdd8c48baaa8b022f
    constructor(address agentIdAddress) {
        if (agentIdAddress == address(0)) revert InvalidAgentIdAddress();
        agentId = IAgentID(agentIdAddress);
    }

    // ------------------------------------------------------------------------
    // Bounty lifecycle
    // ------------------------------------------------------------------------

    /// @notice Post a bounty and lock its reward in escrow.
    /// @param title Short title of the work.
    /// @param description What has to be done.
    /// @param deadline Unix timestamp after which the requester may reclaim.
    /// @return id The new bounty id.
    function postBounty(
        string calldata title,
        string calldata description,
        uint256 deadline
    ) external payable returns (uint256 id) {
        if (msg.value == 0) revert ZeroReward();
        if (bytes(title).length == 0) revert EmptyTitle();
        if (deadline <= block.timestamp) revert DeadlineInPast();

        id = bountyCount;
        bounties[id] = Bounty({
            id: id,
            requester: msg.sender,
            agent: address(0),
            title: title,
            description: description,
            reward: msg.value,
            deadline: deadline,
            status: Status.Open,
            proof: ""
        });
        bountyCount += 1;

        emit BountyPosted(id, msg.sender, msg.value, deadline);
    }

    /// @notice Claim an open bounty. Only an address holding an Agent ID
    ///         may claim. The requester cannot claim their own bounty.
    /// @param bountyId The bounty to claim.
    function claimBounty(uint256 bountyId) external {
        Bounty storage b = _bounty(bountyId);
        if (b.status != Status.Open) revert BountyNotOpen();
        if (block.timestamp > b.deadline) revert DeadlinePassed();
        if (msg.sender == b.requester) revert CallerIsRequester();
        if (agentId.balanceOf(msg.sender) == 0) revert NoAgentId();

        b.agent = msg.sender;
        b.status = Status.Claimed;

        emit BountyClaimed(bountyId, msg.sender);
    }

    /// @notice Submit proof of completion. Only the claiming agent, and
    ///         only while the bounty is claimed and before the deadline.
    /// @param bountyId The bounty being completed.
    /// @param proof Proof text or URI (e.g. a link to the deliverable).
    function submitProof(uint256 bountyId, string calldata proof) external {
        Bounty storage b = _bounty(bountyId);
        if (b.status != Status.Claimed) revert BountyNotClaimed();
        if (msg.sender != b.agent) revert NotClaimingAgent();
        if (block.timestamp > b.deadline) revert DeadlinePassed();
        if (bytes(proof).length == 0) revert EmptyProof();

        b.proof = proof;
        b.status = Status.ProofSubmitted;

        emit ProofSubmitted(bountyId, msg.sender, proof);
    }

    /// @notice Approve a submitted proof. Releases the escrowed reward to
    ///         the claiming agent and increments their reputation.
    ///         Only the requester, and only after proof was submitted.
    /// @param bountyId The bounty to approve.
    function approveBounty(uint256 bountyId) external nonReentrant {
        Bounty storage b = _bounty(bountyId);
        if (b.status != Status.ProofSubmitted) revert NoProofSubmitted();
        if (msg.sender != b.requester) revert NotRequester();

        b.status = Status.Completed;
        completedBounties[b.agent] += 1;

        emit BountyApproved(bountyId, b.agent, b.reward);

        (bool ok, ) = b.agent.call{value: b.reward}("");
        if (!ok) revert RewardTransferFailed();
    }

    /// @notice Reclaim the escrowed reward after the deadline, when the
    ///         bounty was not approved. Only the requester.
    /// @param bountyId The bounty to reclaim.
    function reclaimBounty(uint256 bountyId) external nonReentrant {
        Bounty storage b = _bounty(bountyId);
        if (
            b.status != Status.Open &&
            b.status != Status.Claimed &&
            b.status != Status.ProofSubmitted
        ) revert CannotReclaim();
        if (msg.sender != b.requester) revert NotRequester();
        if (block.timestamp <= b.deadline) revert DeadlineNotPassed();

        b.status = Status.Reclaimed;

        emit BountyReclaimed(bountyId, msg.sender, b.reward);

        (bool ok, ) = msg.sender.call{value: b.reward}("");
        if (!ok) revert RewardTransferFailed();
    }

    // ------------------------------------------------------------------------
    // Views
    // ------------------------------------------------------------------------

    /// @notice Fetch a bounty by id.
    function getBounty(uint256 bountyId) external view returns (Bounty memory) {
        return _bounty(bountyId);
    }

    /// @notice On-chain reputation: how many bounties an agent completed.
    function getCompletedBounties(address agent) external view returns (uint256) {
        return completedBounties[agent];
    }

    /// @notice Whether an address holds an Agent ID (and can therefore claim).
    function isAgentIdHolder(address account) external view returns (bool) {
        return agentId.balanceOf(account) > 0;
    }

    // ------------------------------------------------------------------------
    // Internal
    // ------------------------------------------------------------------------
    function _bounty(uint256 bountyId) internal view returns (Bounty storage b) {
        if (bountyId >= bountyCount) revert BountyDoesNotExist();
        b = bounties[bountyId];
    }
}
