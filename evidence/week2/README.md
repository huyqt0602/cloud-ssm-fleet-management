# MINH CHỨNG TUẦN 2

Ảnh chụp CloudShell/Console **thể hiện Account ID, Region và thời gian** (cách chụp xem `evidence/week1/README.md`). Ảnh tự chụp trên AWS Academy Learner Lab của sinh viên (Account ID `471112863410`, `us-east-1`, ngày 18/12/2026).

| Mã việc | Tên file | Nội dung |
| :-: | --- | --- |
| W2-02 | `02a_deploy_fleet_script_part1.png`, `02a_deploy_fleet_script_part2.png` | `06_deploy_fleet.sh`: stack tạo xong, 4 EC2 running, 4 node Online (6 PASS, 0 FAIL) |
| | `02b_cloudformation_fleet_stack.png` | CloudFormation: stack `ssmfleet-fleet` CREATE_COMPLETE |
| | `02c_ec2_instances.png` | EC2 → Instances: 4 máy running ở 2 AZ |
| | `02d_instance_tags.png` | Tab Tags của một instance |
| W2-03 | `03a_verify_iam_ssm_part1.png`, `03a_verify_iam_ssm_part2.png` | `07_verify_iam_ssm.sh`: LabInstanceProfile → LabRole, 4 EC2 gắn profile, 4 node Online |
| | `03b_ec2_iam_role_console.png` | EC2 → Security → IAM Role |
| W2-04 | `04a_session_manager_script_part1.png`, `04a_session_manager_script_part2.png` | `08_check_session_manager.sh` (lần chạy lại): 4 máy connected, phiên chạy lệnh thành công |
| | `04b_session_console_linux.png`, `04c_session_console_windows.png` | Console Session Manager: shell Linux, PowerShell Windows |
| | `04d_session_history.png` | Session history |
| | `04e_session_manager_first_run.png` | Lần chạy đầu của `08`: 4 PASS, 2 FAIL (sự cố ghi trong worklog) |
| W2-05 | `05a_fleet_manager_script.png` | `09_check_fleet_manager.sh`: 4 node Online (5 PASS, 0 FAIL) |
| | `05b_fleet_manager_nodes.png`, `05c_fleet_manager_node_details.png` | Console Fleet Manager: Managed nodes, Node details |
| W2-06 | `06a_run_command_script_part1.png`, `06a_run_command_script_part2.png` | `10_run_command_by_tag.sh`: Linux 2/2 và Windows 2/2 Success (3 PASS, 0 FAIL) |
| | `06b_run_command_console.png` | Run Command → Command history *(chụp bổ sung)* |
| W2-07 | `07a_verify_week2.png` | `12_verify_week2.sh` *(chụp bổ sung)* |
| | `07b_fleet_stopped.png` | `11_fleet_power.sh stop`: 4 EC2 stopped (2 PASS, 0 FAIL) |
