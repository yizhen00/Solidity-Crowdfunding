// SPDX-License-Identifier: GPL-3.0
pragma solidity >=0.8.2 <0.9.0;

contract Crowdfunding {

    address public owner;        // 發起人
    uint256 public goal;         // 目標金額 (wei)
    uint256 public deadline;     // 截止時間 (timestamp)
    uint256 public totalRaised;  // 已籌金額
    bool public withdrawn;       // 發起人是否已領走

    mapping(address => uint256) public contributions; // 每人捐款紀錄

    // 事件 (Event) - 方便前端監聽
    event Donated(address donor, uint256 amount);
    event Withdrawn(address owner, uint256 amount);
    event Refunded(address donor, uint256 amount);

    // 建構子：設定目標金額(ether) 與 募資天數
    constructor(uint256 _goalInEther, uint256 _durationInDays) {
        owner = msg.sender;
        goal = _goalInEther * 1 ether;
        deadline = block.timestamp + (_durationInDays * 1 days);
        withdrawn = false;
    }

    // 捐款
    function donate() public payable {
        require(block.timestamp < deadline, "Fundraising has ended.");
        require(msg.value > 0, "Donation must be greater than 0.");

        contributions[msg.sender] += msg.value;
        totalRaised += msg.value;

        emit Donated(msg.sender, msg.value);
    }

    // 發起人領款
    // 允許兩種情況提款：
    // 1. 達標且時間截止
    // 2. 達標且尚未截止（提前達標可立即領走）
    function withdraw() public {
        require(msg.sender == owner, "Only owner can withdraw.");
        require(totalRaised >= goal, "Goal not reached.");
        require(!withdrawn, "Already withdrawn.");

        // 若尚未截止，需已達標才能提前領走；若已截止，達標即可領
        // 以上條件已由 totalRaised >= goal 涵蓋，無需額外限制截止時間

        withdrawn = true;
        uint256 amount = address(this).balance;
        payable(owner).transfer(amount);

        emit Withdrawn(owner, amount);
    }

    // 退款（未達標且已截止）
    function refund() public {
        require(block.timestamp >= deadline, "Fundraising is still ongoing.");
        require(totalRaised < goal, "Goal was reached, no refund.");
        require(contributions[msg.sender] > 0, "No contribution to refund.");

        uint256 amount = contributions[msg.sender];
        contributions[msg.sender] = 0;
        payable(msg.sender).transfer(amount);

        emit Refunded(msg.sender, amount);
    }

    // 查詢合約餘額
    function getBalance() public view returns (uint256) {
        return address(this).balance;
    }

    // 查詢是否達標
    function isGoalReached() public view returns (bool) {
        return totalRaised >= goal;
    }

    // 查詢是否已截止
    function isDeadlinePassed() public view returns (bool) {
        return block.timestamp >= deadline;
    }

    // 查詢剩餘時間（秒）
    function timeLeft() public view returns (uint256) {
        if (block.timestamp >= deadline) return 0;
        return deadline - block.timestamp;
    }
}
