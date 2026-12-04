// This is a manifest file that'll be compiled into application.js, which will include all the files
// listed below.
//
// Any JavaScript/Coffee file within this directory, lib/assets/javascripts, or any plugin's
// vendor/assets/javascripts directory can be referenced here using a relative path.
//
// It's not advisable to add code directly here, but if you do, it'll appear at the bottom of the
// compiled file. JavaScript code in this file should be added after the last require_* statement.
//
// Read Sprockets README (https://github.com/rails/sprockets#sprockets-directives) for details
// about supported directives.
//
//= require rails-ujs
//= require activestorage
//= require turbolinks
//= require jquery
//= require bootstrap
//= require_tree .

//= require jquery_ujs
//= require clipboard


    $(document).ready(function(){

      var clipboard = new Clipboard('.clipboard-btn');
      console.log(clipboard);

      });

    // 作品/人物の新規・編集フォーム共用。「通称」欄からフォーカスが外れたとき、
    // MeCabによる読みの推定値を「読み」欄に自動で入れる(保存前に手で直せる)。
    // documentへの委譲バインドなので、Turbolinksでのページ遷移後も効く。
    // 既にyomi欄に値が入っている場合は上書きしない(編集済みの読みを守る)。
    $(document).on('blur', '.yomi-source', function(){
      var $aka = $(this);
      var $yomi = $aka.closest('form').find('.yomi-target');
      var text = $aka.val();
      if ($yomi.length === 0 || !text || $yomi.val()) { return; }
      $.get('/yomiPreview', { text: text }, function(data){
        $yomi.val(data.yomi);
      });
    });



