LAMBDA_DIR=src/lambda
BUILD_DIR=lambda_build
ZIP=lambda.zip

build:
	rm -rf $(BUILD_DIR) $(ZIP)
	mkdir -p $(BUILD_DIR)
	uv pip install . --target $(BUILD_DIR)
	cp $(LAMBDA_DIR)/ingest_to_iceberg.py $(BUILD_DIR)/handler.py
	cd $(BUILD_DIR) && zip -r ../$(ZIP) .
