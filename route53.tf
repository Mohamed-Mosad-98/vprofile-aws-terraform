resource "aws_route53_zone" "vprofile_zone" {
  name = "vprofile.internal"

  vpc {
    vpc_id = aws_vpc.vprofile_vpc.id
  }
}

resource "aws_route53_record" "db_record" {
  zone_id = aws_route53_zone.vprofile_zone.zone_id
  name    = "db01.vprofile.internal"
  type    = "CNAME"
  ttl     = 300

  records = [
    aws_db_instance.vprofile_rds.address
  ]
}

resource "aws_route53_record" "mc_record" {
  zone_id = aws_route53_zone.vprofile_zone.zone_id
  name    = "mc01.vprofile.internal"
  type    = "CNAME"
  ttl     = 300

  records = [
    aws_elasticache_cluster.vprofile_memcached.cluster_address
  ]
}

resource "aws_route53_record" "rmq_record" {
  zone_id = aws_route53_zone.vprofile_zone.zone_id
  name    = "rmq01.vprofile.internal"
  type    = "CNAME"
  ttl     = 300

  records = [
    replace(
      replace(
        aws_mq_broker.vprofile_rmq.instances[0].endpoints[0],
        "amqps://",
        ""
      ),
      ":5671",
      ""
    )
  ]
}