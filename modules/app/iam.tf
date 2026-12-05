# --- Execution role: used by ECS to pull the image and write logs -------------
resource "aws_iam_role" "execution" {
  name               = "${var.name}-execution"
  assume_role_policy = data.aws_iam_policy_document.ecs_tasks_assume.json
}

resource "aws_iam_role_policy_attachment" "execution" {
  role       = aws_iam_role.execution.name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AmazonECSTaskExecutionRolePolicy"
}

# --- Task role: used by the application code at runtime -----------------------
# No permissions yet: the nginx test image makes no AWS calls.
resource "aws_iam_role" "task" {
  name               = "${var.name}-task"
  assume_role_policy = data.aws_iam_policy_document.ecs_tasks_assume.json

}


resource "aws_iam_role_policy" "task_secrets" {
  name   = "read-app-secret"
  role   = aws_iam_role.task.id
  policy = data.aws_iam_policy_document.task_secrets.json
}
