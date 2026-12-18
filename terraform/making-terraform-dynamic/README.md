# Variables, Locals, Basic Functions: Make Terraform Dynamic

## Data Types Revisited 

Primitive: String, Number, Boolean
Collections: Maps, Lists, Sets 
What are complex types 
Null and Literals 
Splat 

https://developer.hashicorp.com/terraform/language/expressions/types
## Scope and Parameterization: Variables and Locals

## Input Variables: Parameterization

Why are variables needed? 
Type Convrsion and constraints 
Variables can only contains literals, no other expression

## Local Values (AKA Local Variables): Reusable values

When to use locals 
Locals can contain any expression 
Locals blocks can be used any amount of times 
Locals scope 
Locals dependencies in the graph 

## Basic Functions 

What are functions? 
built in vs provider functions 
arguments and return values

### Type Conversion

These simply convert one data type to another (if possible) or return an error

tostring()
tonumber()
tobool()
tolist()
toset()

## Easy examples

min()
join()
upper()
mention expansion operator 

### File and Data Processing

file()
jsonencode()

### Networking 

cidrsubnet
cidrhost


## Terraform CLI Arguments with Variables and -tfvars