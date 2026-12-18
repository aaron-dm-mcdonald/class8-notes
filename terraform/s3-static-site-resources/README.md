# S3 Static Site Lab

## Introduction

The goal of this lab is to recreate Maarek's static website lab (with a few minor changes). If a configuration isn't explicitly specified here, assume it matches Maarek's setup. Everything must be provisioned with Terraform: running `terraform apply` should give you a fully working website in a few seconds and output the static website endpoint (URL), and running `terraform destroy` should complete with no errors.

## Critical Prerequisites

- Create a **new project** (a new directory and a new state file).
- Copy my `.gitignore` file into your working directory.
- Update the `key` argument in your remote state block. **Do not** create a new remote backend bucket; reuse your existing one.
- Use `us-west-2` as the AWS region.
- Use the latest version of the AWS provider.

## Guidelines

- Automate **everything** using Terraform.
- Both `terraform apply` and `terraform destroy` must run without errors.
- This should create an S3 Bucket and any other needed resources to configure it with a static website endpoint. 
- This bucket must have at least 5 objects (I provide these)
- `terraform apply` must produce one output displaying the static website's endpoint (URL).
 - The web assets are provided for you (the HTML, CSS, and JS were generated with AI). If you want to customize them *after* finishing the lab, go for it. I've added comments in the HTML showing where to make edits, and you're welcome to swap in any image you like. This part is completely optional.
 - Your bucket must produce an error when you attempt to go down a path that is not valid and that error page must be the one provided. For example, `http://my-bucket.s3-website-us-west-2.amazonaws.com/DOES-NOT-EXIST` should return the error page. 
 - Try to stay within the guidelines of the [style guide](https://developer.hashicorp.com/terraform/language/style). Particularly when it comes to code block labels (local names). 

Complete this however you like, following the same workflow we use on Sundays. Try not to use AI for this lab. It's relatively straightforward, so it's great practice for reading the documentation. Feel free to work in groups, but write your own code. Take notes on your questions, design decisions, and the documentation you reference, and be prepared to explain everything you built.

## Provided Resources

All needed static assets are given in the `site/` directory.

The bucket policy introduces a few concepts we haven't covered yet (and there is more than one way to write it, with some nuance), so I've provided it [here](./assets/iam.tf). Check out these links for more context:

- [HCL `jsonencode()` Function](https://developer.hashicorp.com/terraform/language/functions/jsonencode)
- [String Interpolation in HCL](https://developer.hashicorp.com/terraform/language/expressions/strings#interpolation)
- [Terraform `depends_on` Meta-Argument](https://developer.hashicorp.com/terraform/language/meta-arguments/depends_on)
- [Terraform Registry: `aws_s3_bucket_policy`](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/s3_bucket_policy)
- [AWS S3 Bucket Policies User Guide](https://docs.aws.amazon.com/AmazonS3/latest/userguide/bucket-policies.html)
- [AWS S3 Static Website Permissions Guide](https://docs.aws.amazon.com/AmazonS3/latest/userguide/WebsiteAccessPermissionsReqd.html)
- [Blocking Public Access to Your Amazon S3 Storage](https://docs.aws.amazon.com/AmazonS3/latest/userguide/access-control-block-public-access.html): Explains why public bucket policies fail by default.
- [Hosting a Static Website Using Amazon S3](https://docs.aws.amazon.com/AmazonS3/latest/userguide/WebsiteHosting.html): High-level overview of S3 website endpoints vs. REST endpoints.

I don't think this is strictly necessary, but here is an [architecture diagram](./assets/architecture-v2.webp). Organize your files like [this](./assets/fire-dir.PNG). The files in the completed bucket should look like [this](./assets/bucket-contents.PNG). Feel free to name your Terraform files whatever you want, or just use my filenames. The completed website should look like [this](http://test-bucket-aaron-mcd-24364.s3-website-us-west-2.amazonaws.com) and the error page should look like [this](http://test-bucket-aaron-mcd-24364.s3-website-us-west-2.amazonaws.com/potato). 

## Hints & Strategy

- **Output:** Output the static website endpoint, not the endpoint of the `index.html` object. Reference [Terraform Output Values](https://developer.hashicorp.com/terraform/language/values/outputs) if you need a refresher on syntax.
- **Keep it simple:** Build and test one resource at a time. Don't overcomplicate it.
- **Documentation:** *Every* resource you need is in the S3 section of the AWS Provider documentation in the Terraform Registry.
- **Planning:** Consider writing down the resources you know you'll need first, or think about the AWS CLI commands you'd run, as they map almost one-to-one with the Terraform resources.
- **No ACLs:** Do not use S3 Access Control Lists (ACLs).

### For Object Resources Only

- Upload objects to the **root** of the bucket (no "folders"), otherwise you will need to edit the HTML paths.
- The `etag` argument is technically optional, but without it Terraform won't detect local edits to your files on future `terraform apply` runs. 
- You **must** set the `content_type` argument. Without it, S3 won't tell browsers how to render the files (and will prompt visitors to download them instead). The Terraform docs include an example, and you can look up valid values in the [MIME Types Guide](https://developer.mozilla.org/en-US/docs/Web/HTTP/Guides/MIME_types/Common_types).
- If you see path expressions like `${path.module}` in the documentation for file paths, you can ignore or remove them. They aren't necessary here (though they don't hurt) since all of our code lives in the root module, so relative file paths work fine.

## Bonus Challenges (After Completing the Lab)

- *(Easiest)* Have Terraform automatically generate a unique bucket name so you don't have to pick one manually.
- Use string interpolation to make your website URL output "clickable" (so you can Ctrl/Cmd+click it in VS Code).
- If you did not use the `etag =` argument for object resources then try to add them now. Check this out to see what it does: [Terraform `filemd5()` Function](https://developer.hashicorp.com/terraform/language/functions/filemd5).
- Research [Terraform Filesystem & Workspace Info (Path Expressions)](https://developer.hashicorp.com/terraform/language/expressions/references#filesystem-and-workspace-info) (`path.module`, `path.root`, and `path.cwd`), learn when to use them, and try using one in your code. Why aren't they necessary for this lab?
- Write an CLI command using outputs and `terraform output` to pull your bucket policy and save it as `policy.json`.
- *(Hardest)* Rewrite the IAM bucket policy using the [`aws_iam_policy_document` Data Source](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/data-sources/iam_policy_document) + `resource` pattern shown in the Terraform Registry example.
