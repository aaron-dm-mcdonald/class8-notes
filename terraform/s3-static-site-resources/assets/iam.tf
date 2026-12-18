# There are 3 lines that need to be edited here
# Line 6 and 15 need your bucket's local name
# Line 22 needs some editing (see below)

resource "aws_s3_bucket_policy" "site" {
  bucket = aws_s3_bucket.site.id
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid       = "PublicReadGetObject"
        Effect    = "Allow"
        Principal = "*"
        Action    = "s3:GetObject"
        Resource  = "${aws_s3_bucket.site.arn}/*"
      }
    ]
  })

  # You need an explicit dependency for the code block that handles public access blocking
  # ...make sure you understand why
  depends_on = 
}
