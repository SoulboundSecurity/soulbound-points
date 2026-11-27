// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import "../src/SoulBoundPoints.sol";

contract Nominee {
    function accept(SoulBoundPoints sbp) external {
        sbp.acceptController();
    }
}

/// @notice The controller role is handed over in two steps: the controller
///         nominates, and the role moves only when the nominee accepts.
///         No test library: a failed require fails the test.
contract ControllerHandoverTest {
    SoulBoundPoints private sbp;
    Nominee private nominee;

    function setUp() public {
        sbp = new SoulBoundPoints(address(1), address(2), address(this));
        nominee = new Nominee();
    }

    function testNominationAloneChangesNothing() public {
        sbp.transferController(address(nominee));
        require(sbp.controller() == address(this), "controller moved before acceptance");
        sbp.setMinter(address(3));
        require(sbp.minter() == address(3), "controller could not rotate the minter");
    }

    function testRoleMovesOnlyWhenTheNomineeAccepts() public {
        sbp.transferController(address(nominee));
        nominee.accept(sbp);
        require(sbp.controller() == address(nominee), "nominee is not the controller");
        require(sbp.pendingController() == address(0), "nomination was not cleared");
        try sbp.setMinter(address(3)) {
            revert("the old controller kept the role");
        } catch { }
    }

    function testOnlyTheNomineeCanAccept() public {
        sbp.transferController(address(nominee));
        try sbp.acceptController() {
            revert("the controller accepted its own nomination of another address");
        } catch { }
        Nominee other = new Nominee();
        try other.accept(sbp) {
            revert("an address that was not nominated accepted");
        } catch { }
        require(sbp.controller() == address(this), "controller changed");
    }

    function testAWrongNominationIsHarmlessAndReplaceable() public {
        sbp.transferController(address(0xdead));
        require(sbp.controller() == address(this), "controller moved to an address that never accepted");
        sbp.setMinter(address(3));
        sbp.transferController(address(nominee));
        nominee.accept(sbp);
        require(sbp.controller() == address(nominee), "the corrected nomination did not take");
    }
}
