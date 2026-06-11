
def result = []

try {
    // Execute AWS CLI to list VPCs
    def proc = ['bash', '-c',
        'aws ec2 describe-vpcs --region us-east-1 ' +
        '--query "Vpcs[*].[VpcId,CidrBlock,Tags[?Key==\'Name\'].Value|[0]]" ' +
        '--output text'
    ].execute()

    proc.waitFor()
    def output = proc.text.trim()

    if (output) {
        output.split('\n').each { line ->
            def parts = line.split('\t')
            if (parts.size() >= 2) {
                def vpcId   = parts[0].trim()
                def cidr    = parts[1].trim()
                def name    = parts.size() > 2 ? parts[2].trim() : 'unnamed'
                // Format: "vpc-xxxx | 10.0.0.0/16 | my-vpc-name"
                result.add("${vpcId} | ${cidr} | ${name}")
            }
        }
    }

    if (result.isEmpty()) {
        result.add("No VPCs found in us-east-1")
    }
} catch (Exception e) {
    result.add("ERROR: Could not fetch VPCs - ${e.message}")
}

return result
