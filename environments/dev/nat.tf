# The private route table belongs to accounts/dev; we only look it up here.
data "aws_route_table" "private" {
  vpc_id = data.aws_vpc.main.id

  filter {
    name   = "tag:Name"
    values = ["${var.project}-private-rt"]
  }
}

# Static public IPv4 address that all outbound traffic will appear to come from.
resource "aws_eip" "nat" {
  domain = "vpc"

  tags = { Name = "${var.project}-${var.environment}-nat-eip" }
}

# The NAT gateway lives in a PUBLIC subnet (one is enough for dev).
resource "aws_nat_gateway" "main" {
  allocation_id = aws_eip.nat.id
  subnet_id     = sort(data.aws_subnets.public.ids)[0]

  tags = { Name = "${var.project}-${var.environment}-nat" }
}

# Private subnets send everything not local to the NAT gateway.
resource "aws_route" "private_to_nat" {
  route_table_id         = data.aws_route_table.private.id
  destination_cidr_block = "0.0.0.0/0"
  nat_gateway_id         = aws_nat_gateway.main.id
}