// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

contract NumberDuel {
    struct Round {
        uint256 ticketPrice;
        uint256 pool;
        uint256 target;
        address winner;
        uint256 winningGuess;
        bool ended;
        uint256 deadline;
        uint256 createdAt;
    }

    Round[] public rounds;
    mapping(uint256 => mapping(address => uint256)) public guesses;
    mapping(uint256 => address[]) public players;

    function createRound(uint256 ticketPrice, uint256 durationHours) external returns (uint256) {
        uint256 id = rounds.length;
        rounds.push(Round(ticketPrice, 0, 0, address(0), 0, false, block.timestamp + durationHours * 1 hours, block.timestamp));
        return id;
    }

    function enter(uint256 roundId, uint256 guess) external payable {
        Round storage r = rounds[roundId];
        require(!r.ended, "Round ended");
        require(block.timestamp < r.deadline, "Deadline passed");
        require(msg.value == r.ticketPrice, "Wrong price");
        require(guesses[roundId][msg.sender] == 0, "Already entered");
        require(guess >= 1 && guess <= 1000, "Guess 1-1000");
        guesses[roundId][msg.sender] = guess;
        players[roundId].push(msg.sender);
        r.pool += msg.value;
    }

    function reveal(uint256 roundId) external {
        Round storage r = rounds[roundId];
        require(block.timestamp >= r.deadline, "Not yet");
        require(!r.ended, "Already revealed");
        require(players[roundId].length > 0, "No players");
        r.ended = true;
        r.target = (uint256(keccak256(abi.encodePacked(block.timestamp, block.prevrandao, roundId))) % 1000) + 1;
        address winner = players[roundId][0];
        uint256 closest = diff(guesses[roundId][winner], r.target);
        for (uint256 i = 1; i < players[roundId].length; i++) {
            uint256 d = diff(guesses[roundId][players[roundId][i]], r.target);
            if (d < closest) { closest = d; winner = players[roundId][i]; }
        }
        r.winner = winner;
        r.winningGuess = guesses[roundId][winner];
        payable(winner).transfer(r.pool);
    }

    function diff(uint256 a, uint256 b) internal pure returns (uint256) { return a > b ? a - b : b - a; }
    function getRound(uint256 id) external view returns (Round memory) { return rounds[id]; }
    function totalRounds() external view returns (uint256) { return rounds.length; }
}
