resource "aws_cloudfront_function" "redirect" {
  name    = "${var.project}-${var.environment}-redirect-${var.name}"
  runtime = "cloudfront-js-2.0"
  publish = true

  code = <<-EOF
    function handler(event) {
      var request = event.request;
      var uri = request.uri === '/' ? '' : request.uri;

      var qs = '';
      for (var key in request.querystring) {
        var param = request.querystring[key];
        var values = param.multiValue || [param];
        for (var i = 0; i < values.length; i++) {
          if (qs) qs += '&';
          qs += key + '=' + values[i].value;
        }
      }

      return {
        statusCode: 301,
        headers: {
          location: { value: '${var.redirect_to}' + uri + (qs ? '?' + qs : '') },
          'cache-control': { value: 'max-age=2678400' }
        }
      };
    }
  EOF
}