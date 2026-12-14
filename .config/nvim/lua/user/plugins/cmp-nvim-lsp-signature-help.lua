return {
	"hrsh7th/cmp-nvim-lsp-signature-help",
	lazy = true,
	config = function()
		if vim.fn.has("nvim-0.11") == 0 then
			return
		end

		local source = require("cmp_nvim_lsp_signature_help")
		if type(source._get_client) ~= "function" then
			return
		end

		-- Upstream still calls client.request with dot syntax and searches all
		-- buffers for a client. Adapt only the client returned to this source.
		source._get_client = function()
			local client = vim.lsp.get_clients({ bufnr = 0, method = "textDocument/signatureHelp" })[1]
			if not client then
				return nil
			end

			local source_client = {
				offset_encoding = client.offset_encoding,
				server_capabilities = client.server_capabilities,
			}
			source_client.request = function(first, ...)
				if first == source_client then
					return client:request(...)
				end
				return client:request(first, ...)
			end
			return source_client
		end
	end,
}
