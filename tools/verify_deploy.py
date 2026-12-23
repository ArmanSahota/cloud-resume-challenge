"""Read-only comparison of a committed release with CloudFront and AWS Lambda."""
import argparse
import io
import json
import subprocess
import sys
import urllib.request
import urllib.parse
import zipfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
SITE = "https://drlppvbkykx4i.cloudfront.net"
def run(*args):
    return subprocess.check_output(args,cwd=ROOT)
def get(url):
    with urllib.request.urlopen(url,timeout=20) as response:
        return response.read()
def main():
    parser=argparse.ArgumentParser()
    parser.add_argument('--ref',default='HEAD')
    parser.add_argument('--profile',default='cloud-resume')
    parser.add_argument('--frontend-only',action='store_true')
    args=parser.parse_args()
    ref=run('git','rev-parse','--verify',args.ref+'^{commit}').decode().strip()
    print('Checking', ref)
    paths=run('git','ls-tree','-r','--name-only',ref,'frontend/').decode().splitlines()
    if 'frontend/index.html' not in paths:
        sys.exit('Missing committed frontend. Run after committing the update.')
    failed=[]
    def check(label,path,fetch):
        try:
            expected=run('git','show',ref+':'+path)
            actual=fetch()
            if actual==expected:
                print('MATCH',label)
                return
            print('DIFFERENT',label)
        except Exception as exc:
            # Never log signed Lambda download URLs.
            print('UNAVAILABLE',label,type(exc).__name__)
        failed.append(label)
    for path in paths:
        route='/'+urllib.parse.quote(path[len('frontend/'):])
        check(route,path,lambda:get(SITE+route))
    check('/','frontend/index.html',lambda:get(SITE+'/'))
    if not args.frontend_only:
        for name in ('connect','disconnect','visitor','broadcast'):
            function='cloud-resume-'+name
            def handler():
                result=json.loads(run('aws','lambda','get-function','--function-name',function,
                    '--profile',args.profile,'--region','us-west-2','--output','json','--no-cli-pager'))
                if result['Configuration']['LastUpdateStatus']!='Successful':
                    raise RuntimeError('Update incomplete')
                with zipfile.ZipFile(io.BytesIO(get(result['Code']['Location']))) as archive:
                    return archive.read('lambda_function.py')
            check(function,'backend/functions/'+name+'/lambda_function.py',handler)
    if failed:
        sys.exit('Check failed for '+', '.join(failed))
    print('All requested files match. Test live counter behavior separately.')
if __name__=='__main__':
    main()
