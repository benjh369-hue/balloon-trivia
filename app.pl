use Mojolicious::Lite -signatures;
use Mojo::File 'path';
use Mojo::JSON qw(decode_json encode_json);

my $file    = path('players.json');
my %BLOCKED = map { $_ => 1 } qw(ben benjamin);

sub load_players { -e $file ? decode_json($file->slurp) : {} }

get '/' => sub ($c) { $c->reply->static('index.html') };

get '/api/scores' => sub ($c) {
    my $players = load_players();
    my @board = map { { name => $_, points => $players->{$_}{points}, games => $players->{$_}{games} } }
                keys %$players;
    @board = sort { $b->{points} <=> $a->{points} } @board;
    splice(@board, 10) if @board > 10;
    $c->render(json => \@board);
};

post '/api/scores' => sub ($c) {
    my $d     = $c->req->json // {};
    my $name  = substr($d->{name} // 'Anonymous', 0, 20);
    my $score = int($d->{score} // -1);

    $name =~ s/^\s+|\s+$//g;
    return $c->render(json => { error => 'Haha nice try.' }, status => 403)
        if $BLOCKED{ lc $name };

    return $c->render(json => { error => 'bad score' }, status => 400)
        if $score < 0 || $score > 5;

    my $players = load_players();
    my $p = $players->{$name} //= { points => 0, games => 0 };
    $p->{points} += $score * 50;
    $p->{games}++;

    $file->spew(encode_json($players));
    $c->render(json => { ok => 1, points => $p->{points} });
};

app->start;
