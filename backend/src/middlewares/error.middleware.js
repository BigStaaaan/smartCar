function errorMiddleware(error, req, res, next) {
  console.error(error);
  if (res.headersSent) return next(error);
  const message =
    error.publicMessage ||
    (error.statusCode && error.statusCode < 500 ? error.message : null) ||
    'Internal server error';
  return res.status(error.statusCode || 500).json({
    error: message,
  });
}

module.exports = errorMiddleware;